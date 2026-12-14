extends Node2D
# First native vertical slice. All baseline numbers come from the audit catalogue.
const FIELD = Rect2(24, 108, 780, 520)
const SCALE = 26.0
const SAVE_PATH = "user://native_migration_v1.json"
var catalog: Dictionary
var balance: Dictionary
var merchant: Dictionary
var heroes_by_id: Dictionary = {}
var rng = RandomNumberGenerator.new()
var stage = 1
var renown = 0
var owned: Array = []
var class_kills: Dictionary = {}
var slots_left = 0
var upgrade_buttons: Dictionary = {}
var campaign_complete = false
var verification_mode = false
var coins = 0
var tower_hp = 0.0
var mode = "prep"
var paused = false
var sandbox = false
var queue: Array = []
var heroes: Array = []
var enemies: Array = []
var shots: Array = []
var spawned = 0
var kills = 0
var boss_spawned = false
var boss_wait = 0.0
var spawn_clock = 0.0
var shot_clock = 0.0
var earned = 0
var aim = Vector2.RIGHT
var status: Label
var message: Label
var buy: Button
var start: Button
var pause_button: Button
var test_toggle: CheckButton
var hero_picker: OptionButton
var add_test: Button
var tree_panel: Window
var last_message = ""
const NATIVE_UPGRADES = ["O-1-G1","O-1-G2","O-1-G3","O-1-G4"]

func _ready():
	rng.randomize()
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if not raw is Dictionary:
		push_error("Missing or invalid migration catalogue.")
		return
	catalog = raw
	balance = catalog.balance
	merchant = catalog.merchant
	for h in balance.heroes:
		heroes_by_id[h.id] = h
	_load_progress()
	_build_ui()
	_prepare()

func _build_ui():
	var title = Label.new()
	title.text = "FANTASY WARRIORS  /  NATIVE MIGRATION 0.1"
	title.position = Vector2(24, 14)
	title.add_theme_font_size_override("font_size", 25)
	add_child(title)
	status = Label.new()
	status.position = Vector2(24, 56)
	status.add_theme_font_size_override("font_size", 19)
	add_child(status)
	message = Label.new()
	message.position = Vector2(24, 650)
	message.size = Vector2(780, 90)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(message)
	var panel = VBoxContainer.new()
	panel.position = Vector2(828, 108)
	panel.custom_minimum_size = Vector2(300, 0)
	panel.add_theme_constant_override("separation", 6)
	add_child(panel)
	var merchant_title = Label.new()
	merchant_title.text = "MERCHANT / PREPARATION"
	panel.add_child(merchant_title)
	buy = _button(panel, "Buy Recruit Pack", _buy_pack)
	start = _button(panel, "Start attempt", _start_or_continue)
	pause_button = _button(panel, "Pause", _toggle_pause)
	_button(panel, "Abandon attempt", _abandon)
	_button(panel, "Browse imported upgrade catalogue", _show_tree)
	for id in NATIVE_UPGRADES:
		var node = _skill_node(id)
		var btn = _button(panel, str(node.name)+" ("+str(_cost(node))+" Renown)", _purchase.bind(id))
		btn.custom_minimum_size.y = 25
		upgrade_buttons[id] = btn
	test_toggle = CheckButton.new()
	test_toggle.text = "Isolated developer test"
	test_toggle.toggled.connect(_toggle_test)
	panel.add_child(test_toggle)
	hero_picker = OptionButton.new()
	for h in balance.heroes:
		hero_picker.add_item(h.name)
	panel.add_child(hero_picker)
	add_test = _button(panel, "Queue selected test hero", _queue_test)
	var note = Label.new()
	note.text = "Aim with mouse or touch. Recruit abilities ported; later specials and full progression pending."
	note.custom_minimum_size = Vector2(300, 0)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(note)

func _button(parent: Control, label: String, action: Callable) -> Button:
	var button = Button.new()
	button.text = label
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _load_progress():
	if verification_mode or not FileAccess.file_exists(SAVE_PATH):
		return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if saved is Dictionary and saved.get("schema", 0) == 1:
		stage = clampi(int(saved.get("stage", 1)), 1, 10)
		renown = maxi(0, int(saved.get("renown", 0)))
		for id in saved.get("owned", []):
			if id in NATIVE_UPGRADES and not id in owned:
				owned.append(id)
		var counts = saved.get("class_kills", {})
		if counts is Dictionary:
			for id in heroes_by_id:
				class_kills[id] = maxi(0,int(counts.get(id,0)))
		campaign_complete = bool(saved.get("campaign_complete",false))

func _save_progress():
	if sandbox or verification_mode:
		return
	var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"schema": 1, "stage": stage, "renown": renown,"owned":owned,"class_kills":class_kills,"campaign_complete":campaign_complete}))

func _prepare():
	mode = "prep"
	paused = false
	coins = _coin_cap()
	slots_left = _slot_cap()
	tower_hp = float(balance.economy.startingTowerHP)
	queue.clear()
	heroes.clear()
	enemies.clear()
	shots.clear()
	spawned = 0
	kills = 0
	earned = 0
	boss_spawned = false
	boss_wait = 0.0
	last_message = "Purchase the Recruit offer or queue test heroes."
	_refresh()

func _buy_pack():
	if mode != "prep" or sandbox or campaign_complete or slots_left <= 0:
		return
	var pack: Dictionary = merchant.packs[0]
	if coins < int(pack.price):
		return
	coins -= int(pack.price)
	slots_left -= 1
	queue.append("pack")
	last_message = "Recruit Pack purchased. The hero is revealed when combat begins."
	_refresh()

func _skill_node(id: String) -> Dictionary:
	for n in catalog.skills.ordinary:
		if n.id == id:
			return n
	return {}

func _cost(node: Dictionary) -> int:
	return int(balance.skill.ordinaryCosts.get(node.id,node.cost))

func _coin_cap() -> int:
	var cap = int(balance.economy.startingCoinMax)
	if "O-1-G3" in owned:
		cap += 2
	for id in class_kills:
		if int(class_kills[id]) >= int(catalog.skills.gateGoals.get(id,999999)):
			cap += int(balance.economy.coinsPerClassGate)
	return cap

func _slot_cap() -> int:
	var cap = int(balance.economy.startingShopSlots)
	for id in ["O-1-G1","O-1-G2","O-1-G4"]:
		if id in owned:
			cap += 1
	return cap

func _purchase(id: String):
	if sandbox or mode != "prep" or campaign_complete or id in owned or not id in NATIVE_UPGRADES:
		return
	var node = _skill_node(id)
	var cost = _cost(node)
	if renown < cost or node.prerequisites != "T1-ROOT":
		return
	var old_coins = _coin_cap()
	var old_slots = _slot_cap()
	renown -= cost
	owned.append(id)
	coins += _coin_cap()-old_coins
	slots_left += _slot_cap()-old_slots
	_save_progress()
	last_message = "Unlocked "+str(node.name)
	_refresh()

func _toggle_test(on: bool):
	if mode != "prep":
		return
	sandbox = on
	_prepare()

func _queue_test():
	if sandbox and mode == "prep":
		queue.append(balance.heroes[hero_picker.selected].id)
		last_message = "Queued: " + str(queue)
		_refresh()

func _draw_pack() -> String:
	var pack: Dictionary = merchant.packs[0]
	var roll = rng.randf()
	for i in range(pack.pool.size()):
		roll -= float(pack.weights[i])
		if roll <= 0.0:
			return pack.pool[i]
	return pack.pool.back()

func _start_or_continue():
	if mode == "won" or mode == "lost":
		if mode == "won" and not sandbox and stage < 10:
			stage += 1
			_save_progress()
		_prepare()
		return
	if mode != "prep" or queue.is_empty() or (campaign_complete and not sandbox):
		return
	for i in range(queue.size()):
		var id = _draw_pack() if queue[i] == "pack" else queue[i]
		var base: Dictionary = heroes_by_id[id]
		var angle = TAU * float(i) / float(queue.size())
		heroes.append({"base":base, "p":Vector2.from_angle(angle)*2.0, "hp":float(base.hp), "cd":0.0,"charge":0.0})
	mode = "battle"
	spawn_clock = 0.0
	shot_clock = 0.0
	var names: PackedStringArray = []
	for h in heroes:
		names.append(str(h.base.name))
	last_message = "Deployed: " + ", ".join(names)
	_refresh()

func _toggle_pause():
	if mode == "battle":
		paused = not paused
		_refresh()

func _abandon():
	if mode == "battle":
		_finish(false)

func _stage_data() -> Dictionary:
	return balance.stages[stage-1]

func _spawn(boss: bool):
	var stats: Dictionary = _stage_data().boss if boss else _stage_data().basic
	var half = FIELD.size / SCALE / 2.0 - Vector2.ONE
	var p = Vector2.ZERO
	if rng.randf() < 0.55:
		p = Vector2(half.x * (-1 if rng.randf() < 0.5 else 1), rng.randf_range(-half.y, half.y))
	else:
		p = Vector2(rng.randf_range(-half.x, half.x), half.y * (-1 if rng.randf() < 0.5 else 1))
	enemies.append({"p":p,"hp":float(stats.hp),"max_hp":float(stats.hp),"damage":float(stats.damage),"speed":float(stats.speed),"period":float(stats.attackPeriod),"cd":float(stats.get("firstDelay",0.65)),"boss":boss})

func _interval() -> float:
	var w: Dictionary = balance.spawn.wavePhases
	var p = float(spawned) / maxf(1.0, float(_stage_data().slots)-1.0)
	if p < float(w.openingFraction):
		return lerpf(float(w.openingStart),float(w.openingEnd),p/float(w.openingFraction))
	if p < float(w.middleEndFraction):
		return lerpf(float(w.openingEnd),float(w.middleEnd),(p-float(w.openingFraction))/(float(w.middleEndFraction)-float(w.openingFraction)))
	return float(w.finalInterval)

func _nearest(origin: Vector2, group: Array, limit: float) -> Dictionary:
	var best: Dictionary = {}
	var distance = limit
	for item in group:
		if item.hp <= 0:
			continue
		var d = origin.distance_to(item.p)
		if d < distance:
			distance = d
			best = item
	return best

func _damage(e: Dictionary, amount: float, hero_id: String):
	if e.hp > 0 and amount > 0:
		e.hp -= amount
		e.last_hero = hero_id

func _nearby(origin: Vector2, radius: float) -> Array:
	var result: Array = []
	for e in enemies:
		if e.hp > 0 and origin.distance_to(e.p) <= radius:
			result.append(e)
	result.sort_custom(func(a,b): return origin.distance_squared_to(a.p) < origin.distance_squared_to(b.p))
	return result

func _recruit_special(h: Dictionary, delta: float):
	var id: String = h.base.id
	if not id in ["knight","archer","mage"]:
		return
	var spec: Dictionary = balance.abilities[id]
	var limit = float(spec.get("chargeSeconds",balance.combat.specialChargeSeconds))
	h.charge = minf(limit,h.charge+delta)
	if h.charge < limit:
		return
	var target = _nearest(h.p,enemies,maxf(float(balance.combat.acquisitionRange),maxf(float(h.base.range),5.0)))
	if target.is_empty():
		return
	match id:
		"knight":
			if h.p.distance_to(target.p) > 2.3:
				return
			for e in _nearby(h.p,float(spec.bashRadius)):
				e.stun = minf(0.5,float(spec.bashStunSeconds)) if e.boss else float(spec.bashStunSeconds)
		"archer":
			var nearby = _nearby(target.p,float(spec.volleyRadius))
			for i in range(mini(nearby.size(),int(spec.volleyArrowCount))):
				_damage(nearby[i],float(spec.volleyDamage),id)
		"mage":
			var current = target
			var used: Array = []
			var multipliers = [1.0,0.8,0.6,0.4]
			for i in range(mini(int(spec.chainJumpCount),multipliers.size())):
				if current.is_empty():
					break
				used.append(current)
				var origin = current.p
				_damage(current,float(spec.chainDamage)*multipliers[i],id)
				current = {}
				for e in _nearby(origin,float(spec.chainJumpRange)):
					if not e in used:
						current = e
						break
	h.charge = 0.0
	last_message = str(h.base.name)+" cast "+str(spec.name)

func _physics_process(delta):
	if mode != "battle" or paused:
		return
	var slots = int(_stage_data().slots)
	if spawned < slots:
		spawn_clock -= delta
		if spawn_clock <= 0.0:
			_spawn(false)
			spawned += 1
			spawn_clock += _interval()
	elif enemies.is_empty() and not boss_spawned:
		boss_wait += delta
		if boss_wait >= float(balance.spawn.bossClearDelay):
			_spawn(true)
			boss_spawned = true
	for h in heroes:
		if h.hp <= 0:
			continue
		_recruit_special(h,delta)
		h.cd = maxf(0.0,h.cd-delta)
		var target = _nearest(h.p,enemies,FIELD.size.length()/SCALE/2.0)
		if target.is_empty():
			continue
		var distance = h.p.distance_to(target.p)
		if distance > float(h.base.range):
			h.p = h.p.move_toward(target.p,float(h.base.walk)*delta)
		elif h.cd <= 0.0:
			_damage(target,float(h.base.damage),h.base.id)
			if h.base.id == "mage":
				var nearby = _nearby(target.p,1.05).filter(func(e): return e != target)
				for i in range(mini(4,nearby.size())):
					_damage(nearby[i],float(h.base.damage)*0.60,h.base.id)
			h.cd = 1.0/maxf(0.01,float(h.base.speed))
	for e in enemies:
		if e.hp <= 0:
			continue
		if float(e.get("stun",0.0)) > 0:
			e.stun = maxf(0.0,float(e.stun)-delta)
			continue
		var target = _nearest(e.p,heroes,float(balance.combat.enemyHeroDetection))
		var goal = Vector2.ZERO if target.is_empty() else Vector2(target.p)
		var reach = 1.1 if target.is_empty() else 0.75
		if e.p.distance_to(goal) > reach:
			e.p = e.p.move_toward(goal,float(e.speed)*delta)
		else:
			e.cd -= delta
			if e.cd <= 0.0:
				if target.is_empty():
					tower_hp = maxf(0.0,tower_hp-float(e.damage))
				else:
					target.hp -= float(e.damage)
				e.cd += float(e.period)
	shot_clock -= delta
	if shot_clock <= 0.0:
		shots.append({"p":Vector2.ZERO,"v":aim*float(balance.towerFire.projectileSpeed)})
		shot_clock += float(balance.towerFire.cooldownSeconds)
	for i in range(shots.size()-1,-1,-1):
		var shot: Dictionary = shots[i]
		var next = shot.p + shot.v*delta
		var consumed = false
		for e in enemies:
			if e.hp > 0 and Geometry2D.get_closest_point_to_segment(e.p,shot.p,next).distance_to(e.p) <= float(balance.towerFire.projectileRadius)+(0.75 if e.boss else 0.35):
				_damage(e,float(balance.towerFire.damage),"")
				consumed = true
				break
		shot.p = next
		if consumed or not FIELD.has_point(_screen(next)):
			shots.remove_at(i)
	for i in range(enemies.size()-1,-1,-1):
		var e: Dictionary = enemies[i]
		if e.hp <= 0.0:
			kills += 1
			if not sandbox and not e.boss and e.get("last_hero","") != "":
				var id = e.last_hero
				class_kills[id] = int(class_kills.get(id,0))+1
			_reward(int(balance.economy.renownByStage[stage-1])*(int(balance.economy.renownBossMultiplier) if e.boss else 1))
			enemies.remove_at(i)
	if tower_hp <= 0.0:
		_finish(false)
	elif boss_spawned and enemies.is_empty():
		_finish(true)
	_refresh()

func _reward(amount: int):
	earned += amount
	if not sandbox:
		renown += amount
		_save_progress()

func _finish(won: bool):
	mode = "won" if won else "lost"
	paused = false
	var minimum = int(balance.economy.renownByStage[stage-1])*int(balance.economy.renownMinimumMultiplier)
	_reward(maxi(0,minimum-earned))
	if won and stage == 10 and not sandbox:
		campaign_complete = true
		_save_progress()
	last_message = ("Stage cleared." if won else "Attempt ended.")+"  Earned "+str(earned)+" Renown"+(" (test only)." if sandbox else ".")
	_refresh()

func _screen(world: Vector2) -> Vector2:
	return FIELD.get_center()+world*SCALE

func _unhandled_input(event):
	if mode != "battle" or paused:
		return
	var p = Vector2.ZERO
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch:
		p = event.position
	else:
		return
	if FIELD.has_point(p) and p.distance_to(FIELD.get_center()) > 1:
		aim = (p-FIELD.get_center()).normalized()

func _refresh():
	status.text = "Stage %02d / 10   |   Coins %d   |   Renown %d   |   Tower %d HP   |   %d defeated" % [stage,coins,renown,ceil(tower_hp),kills]
	message.text = ("Campaign cleared — prestige and Endless are not ported. " if campaign_complete and not sandbox else "")+last_message
	buy.disabled = mode != "prep" or sandbox or campaign_complete or slots_left <= 0 or coins < int(merchant.packs[0].price)
	buy.text = "Recruit Pack · "+str(merchant.packs[0].price)+" coins ("+str(slots_left)+" offers left)"
	for id in upgrade_buttons:
		var node = _skill_node(id)
		upgrade_buttons[id].disabled = sandbox or campaign_complete or mode != "prep" or id in owned or renown < _cost(node)
	start.disabled = mode == "battle" or (mode == "prep" and (queue.is_empty() or (campaign_complete and not sandbox)))
	start.text = "Continue" if mode == "won" or mode == "lost" else "Start attempt"
	pause_button.disabled = mode != "battle"
	pause_button.text = "Resume" if paused else "Pause"
	test_toggle.disabled = mode != "prep"
	add_test.disabled = mode != "prep" or not sandbox
	queue_redraw()

func _draw():
	draw_rect(FIELD,Color("#263b34"))
	draw_rect(FIELD,Color("#a89973"),false,2)
	draw_circle(FIELD.get_center(),24,Color("#cab480"))
	draw_line(FIELD.get_center(),FIELD.get_center()+aim*35,Color.WHITE,2)
	for h in heroes:
		if h.hp > 0:
			draw_circle(_screen(h.p),10,Color(h.base.color))
			_draw_health(_screen(h.p),float(h.hp)/float(h.base.hp),12)
	for e in enemies:
		draw_circle(_screen(e.p),18 if e.boss else 9,Color("#d56a68"))
		_draw_health(_screen(e.p),float(e.hp)/float(e.max_hp),14)
	for shot in shots:
		draw_circle(_screen(shot.p),4,Color("#f4de89"))

func _draw_health(p: Vector2, fraction: float, width: float):
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2,4)),Color("#111820"))
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2*clampf(fraction,0,1),4)),Color("#9be5a0"))

func _show_tree():
	if is_instance_valid(tree_panel):
		tree_panel.popup_centered()
		return
	tree_panel = Window.new()
	tree_panel.title = "Imported skill catalogue — only four shop/economy nodes implemented"
	tree_panel.size = Vector2i(850,620)
	tree_panel.close_requested.connect(tree_panel.hide)
	add_child(tree_panel)
	var list = RichTextLabel.new()
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	list.fit_content = false
	tree_panel.add_child(list)
	var lines: PackedStringArray = []
	for section in ["ordinary","legacy"]:
		lines.append(section.to_upper()+" ("+str(catalog.skills[section].size())+")")
		for n in catalog.skills[section]:
			lines.append("%s | %s | Cost %s\n%s\nRequires: %s\n" % [n.id,n.name,str(n.cost),n.effect,str(n.prerequisites)])
	list.text = "\n".join(lines)
	tree_panel.popup_centered()
