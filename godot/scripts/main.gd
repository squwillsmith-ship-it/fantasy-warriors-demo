extends Node2D
# First native vertical slice. All baseline numbers come from the audit catalogue.
const FIELD = Rect2(24, 108, 780, 520)
const SCALE = 26.0
const SAVE_PATH = "user://native_design_v121.json"
var save_path = SAVE_PATH
var save_io = preload("res://scripts/save_io.gd").new()
var save_failed = false
var catalog: Dictionary
var native_art = preload("res://scripts/native_art.gd").new()
var native_ui = preload("res://scripts/native_ui.gd").new()
var progression = preload("res://scripts/progression_rules.gd").new()
var early_upgrades = preload("res://scripts/recruit_outlaw_upgrades.gd").new()
var mid_upgrades = preload("res://scripts/devotion_occult_upgrades.gd").new()
var campaign = preload("res://scripts/campaign_rules.gd").new()
var design_rules = preload("res://scripts/design_hero_rules.gd").new()
var run_kills = 0
var bounty_earned = 0
var pending_bounty = 0
var prep_bonus = 0
var black_pending = false
var discovered_heroes: Array = []
var owned_skins: Array = []
var skin_streak = 0
var run_clears: Array = []
var endless_wave = 0
var endless_best = 0
var endless_seconds = 0.0
var endless_last: Dictionary = {}
var faction_spawned = 0
var faction_eligible = false
var pending_theft = 0
var attempt_start_renown = 0.0
var attempt_start_coins = 0
var scheduled_kills = 0
var renown_carry = 0.0
var prestige_button: Button
var endless_button: Button
var skin_button: Button
var prestige_confirm: ConfirmationDialog
var saved_preparation: Dictionary = {}
var sandbox_preparation: Dictionary = {}
var commission = ""
var commission_picker: OptionButton
var gateways: Array = []
var run_highest = 0
var shards = 0.0
var legacy_owned: Array = []
var knowledge_remainder = 0
var tree_list: VBoxContainer
var tree_search: LineEdit
var balance: Dictionary
var merchant: Dictionary
var merchant_rules = preload("res://scripts/merchant_rules.gd").new()
var pity_ledger: Array = [0,0,0,0,0]
var pack_opens: Array = [0,0,0,0,0]
var test_merchant = false
var merchant_list: VBoxContainer
var reroll_button: Button
var offer_buttons: Array = []
var reserve_buttons: Array = []
var test_merchant_toggle: CheckButton
var black_market = preload("res://scripts/black_market_preview.gd").new()
var black_preview_button: Button
var black_preview_label: Label
var black_product_buttons: Array = []
var black_pack_picker: OptionButton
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
# Headless simulation suppresses presentation work only, never combat or economy.
var simulation_mode = false
# A physics tick is one transaction; combat tuning is immutable within it.
var in_combat_tick = false
var save_dirty = false
var hud_clock = 0.0
var enemy_index = preload("res://scripts/combat_index.gd").new()
var hero_index = preload("res://scripts/combat_index.gd").new()
var enemy_index_active = false
var hero_index_active = false
var coins = 0
var tower_hp = 0.0
var mode = "prep"
var paused = false
var sandbox = false
var queue: Array = []
var heroes: Array = []
var enemies: Array = []
var shots: Array = []
var traps: Array = []
var hazards: Array = []
var pending_hits: Array = []
var elapsed = 0.0
var totems: Array = []
var next_uid = 1
var necro_round_robin = 0
var boss_rules = preload("res://scripts/boss_rules.gd").new()
var actions = preload("res://scripts/battle_actions.gd").new()
var spell_loadout: Array = []
var spell_buttons: Dictionary = {}
var test_spell_nodes: Array = []
var tower_cycles = 0
var boss_reward_pending = false
var prestige = 0
var attempted_stages: Array = []
var test_prestige = 0
var test_protected = false
var campaign_stage_before_test = 1
var test_stage_picker: OptionButton
var test_prestige_picker: SpinBox
var test_protected_toggle: CheckButton
var wave_plan: Array = []
var enemy_zones: Array = []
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
const NATIVE_UPGRADES = ["D-T1-1","D-T1-2","D-T1-3","D-T1-4","O-TW01","O-TW02"]

func _ready():
	rng.randomize()
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/design-v1.21.json"))
	if not raw is Dictionary:
		push_error("Missing or invalid migration catalogue.")
		return
	catalog = raw
	balance = catalog.balance
	merchant = catalog.merchant
	merchant_rules.setup(merchant,rng)
	progression.setup(catalog)
	for h in balance.heroes:
		heroes_by_id[h.id] = h
	_load_progress()
	native_art.load_art()
	_build_ui()
	native_ui.build(self)
	_prepare(false)
	_restore_preparation(saved_preparation)
	_save_progress()

func _build_ui():
	var title = Label.new()
	title.text = "FANTASY WARRIORS  /  DESIGN V1.21 CANDIDATE"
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
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(828,108)
	scroll.size = Vector2(306,630)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var panel = VBoxContainer.new()
	panel.custom_minimum_size = Vector2(286,0)
	panel.add_theme_constant_override("separation", 6)
	scroll.add_child(panel)
	var merchant_title = Label.new()
	merchant_title.text = "MERCHANT / PREPARATION"
	panel.add_child(merchant_title)
	merchant_list = VBoxContainer.new()
	panel.add_child(merchant_list)
	reroll_button = _button(panel,"Reroll stock",_reroll_shop)
	commission_picker = OptionButton.new()
	commission_picker.item_selected.connect(_commission_changed)
	panel.add_child(commission_picker)
	test_merchant_toggle = CheckButton.new()
	test_merchant_toggle.text = "Test all merchant products"
	test_merchant_toggle.toggled.connect(_toggle_merchant_test)
	panel.add_child(test_merchant_toggle)
	black_preview_button = _button(panel,"Preview Black Market",_black_preview_pressed)
	black_preview_label = Label.new()
	black_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	black_preview_label.custom_minimum_size.x = 280
	panel.add_child(black_preview_label)
	black_pack_picker = OptionButton.new()
	for pack in merchant.packs:
		black_pack_picker.add_item(str(pack.name))
	black_pack_picker.item_selected.connect(func(_value): _refresh())
	panel.add_child(black_pack_picker)
	for i in range(3):
		black_product_buttons.append(_button(panel,"",_black_buy.bind(i)))
	start = _button(panel, "Start attempt", _start_or_continue)
	pause_button = _button(panel, "Pause", _toggle_pause)
	_button(panel, "Abandon attempt", _abandon)
	_button(panel, "Skill tree / pack gates", _show_tree)
	prestige_button = _button(panel,"Prestige",_ask_prestige)
	endless_button = _button(panel,"Enter Endless",_toggle_endless)
	skin_button = _button(panel,"Open skin box (1 Shard)",_open_skin_box)
	prestige_confirm = ConfirmationDialog.new()
	prestige_confirm.confirmed.connect(_prestige_now)
	add_child(prestige_confirm)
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
	test_stage_picker = OptionButton.new()
	for i in range(10):
		test_stage_picker.add_item("Test stage "+str(i+1))
	test_stage_picker.item_selected.connect(_test_stage_changed)
	panel.add_child(test_stage_picker)
	test_prestige_picker = SpinBox.new()
	test_prestige_picker.max_value = 10
	test_prestige_picker.step = 1
	test_prestige_picker.prefix = "Test prestige: "
	test_prestige_picker.value_changed.connect(func(value): test_prestige = int(value))
	panel.add_child(test_prestige_picker)
	test_protected_toggle = CheckButton.new()
	test_protected_toggle.text = "Protected first attempt"
	test_protected_toggle.toggled.connect(func(value): test_protected = value)
	panel.add_child(test_protected_toggle)
	var test_magic = CheckButton.new()
	test_magic.text = "Test all spell / tower upgrades"
	test_magic.toggled.connect(_toggle_test_magic)
	panel.add_child(test_magic)
	for key in actions.SPELLS:
		var button = _button(panel,str(key).capitalize(),_spell_pressed.bind(key))
		spell_buttons[key] = button
	var note = Label.new()
	note.text = "Tap captured heroes to rescue. Equip spells in prep, arm and target in battle. Test magic is isolated."
	note.custom_minimum_size = Vector2(286, 0)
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
	if verification_mode:
		return
	var saved = save_io.read(save_path)
	if saved is Dictionary and saved.get("schema", 0) == 1:
		stage = clampi(int(saved.get("stage", 1)), 1, 10)
		renown = maxi(0, int(saved.get("renown", 0)))
		for id in saved.get("owned", []):
			if progression.nodes.has(id) and not str(id).begins_with("R-") and progression.supported(id) and not id in owned:
				owned.append(id)
		var counts = saved.get("class_kills", {})
		if counts is Dictionary:
			for id in heroes_by_id:
				class_kills[id] = maxi(0,int(counts.get(id,0)))
		campaign_complete = bool(saved.get("campaign_complete",false))
		run_highest = clampi(int(saved.get("run_highest",10 if campaign_complete else stage-1)),0,10)
		prestige = maxi(0,int(saved.get("prestige",0)))
		shards = maxf(0.0,float(saved.get("shards",0)))
		knowledge_remainder = clampi(int(saved.get("knowledge_remainder",0)),0,14)
		renown_carry = clampf(float(saved.get("renown_carry",0)),0,0.999999)
		run_clears = saved.get("run_clears",[])
		discovered_heroes = saved.get("discovered_heroes",[]).filter(func(id): return heroes_by_id.has(id))
		owned_skins = saved.get("owned_skins",[])
		skin_streak = clampi(int(saved.get("skin_streak",0)),0,3)
		endless_wave = maxi(0,int(saved.get("endless_wave",0)))
		endless_best = maxi(0,int(saved.get("endless_best",0)))
		endless_seconds = maxf(0,float(saved.get("endless_seconds",0)))
		endless_last = saved.get("endless_last",{})
		pending_theft = maxi(0,int(saved.get("pending_theft",0)))
		run_kills = maxi(0,int(saved.get("run_kills",0)))
		pending_bounty = clampi(int(saved.get("pending_bounty",0)),0,4)
		black_pending = bool(saved.get("black_pending",false))
		commission = str(saved.get("commission",""))
		saved_preparation = saved.get("preparation",{})
		for key in saved.get("spell_loadout",[]):
			if actions.SPELLS.has(key) and not key in spell_loadout:
				spell_loadout.append(key)
		if saved.get("endless_battle",false):
			endless_last = {"wave":endless_wave,"seconds":endless_seconds,"reason":"Abandoned on reload"}
			endless_wave = 0
			stage = 10
		for tier in saved.get("gateways",[]):
			if int(tier) >= 2 and int(tier) <= 5 and not int(tier) in gateways:
				gateways.append(int(tier))
		for id in saved.get("legacy_owned",[]):
			if str(id).begins_with("R-") and progression.nodes.has(id) and progression.supported(id) and not id in legacy_owned:
				legacy_owned.append(id)
		for i in range(5):
			pity_ledger[i] = clampi(int(saved.get("pity",[0,0,0,0,0])[i]),0,7) if saved.get("pity",[]).size() == 5 else 0
			pack_opens[i] = maxi(0,int(saved.get("pack_opens",[0,0,0,0,0])[i])) if saved.get("pack_opens",[]).size() == 5 else 0
		for value in saved.get("attempted_stages",[]):
			var family = int(value)
			if family >= 1 and family <= 10 and not family in attempted_stages:
				attempted_stages.append(family)

func _save_progress():
	if sandbox or verification_mode:
		return
	if in_combat_tick:
		save_dirty = true
		return
	_flush_progress()

func _flush_progress():
	save_dirty = false
	if sandbox or verification_mode:
		return
	var payload = {"schema": 1, "stage": mini(10,stage+1) if mode == "won" and not campaign_complete and not _endless_active() else stage, "renown": renown,"owned":owned,"class_kills":class_kills,"campaign_complete":campaign_complete,"attempted_stages":attempted_stages,"pity":pity_ledger,"pack_opens":pack_opens,"gateways":gateways,"run_highest":run_highest,"prestige":prestige,"shards":shards,"legacy_owned":legacy_owned,"knowledge_remainder":knowledge_remainder,"renown_carry":renown_carry,"run_clears":run_clears,"discovered_heroes":discovered_heroes,"owned_skins":owned_skins,"skin_streak":skin_streak,"endless_wave":endless_wave,"endless_best":endless_best,"endless_seconds":endless_seconds,"endless_last":endless_last,"endless_battle":_endless_active() and mode == "battle","pending_theft":pending_theft,"run_kills":run_kills,"pending_bounty":pending_bounty,"black_pending":black_pending,"preparation":_preparation_snapshot(),"commission":commission,"spell_loadout":spell_loadout}
	if not save_io.write(save_path,payload):
		if not save_failed:
			push_warning("Campaign save could not be written. Previous valid save retained.")
		save_failed = true
	else:
		save_failed = false

func _endless_active() -> bool:
	return endless_wave > 0 and not sandbox

func _wave_slots() -> int:
	return int(campaign.wave(endless_wave).slots) if _endless_active() else int(_stage_data().slots)

func _prestige_payout() -> int:
	return [3,3,4,4,5,6,8,10,13,15][clampi(run_highest-1,0,9)]

func _ask_prestige():
	if _can_edit_progress() and run_highest > 0:
		prestige_confirm.dialog_text = "Prestige for %d Shards? Ordinary upgrades, gates, Renown and class kills reset. Legacy and skins persist."%_prestige_payout()
		prestige_confirm.popup_centered()

func _prestige_now():
	if not _can_edit_progress() or run_highest == 0:
		return
	shards = round((shards+_prestige_payout())*100.0)/100.0
	prestige += 1
	stage = 1
	run_highest = 0
	run_clears.clear()
	campaign_complete = false
	owned.clear()
	gateways.clear()
	for id in class_kills:
		class_kills[id] = 0
	renown = 2 if _owns("R-E03") else 0
	run_kills = 0
	pending_bounty = 0
	prep_bonus = 0
	black_pending = false
	attempted_stages.clear()
	renown_carry = 0.0
	knowledge_remainder = 0
	pending_theft = 0
	pity_ledger = [0,0,0,0,0]
	pack_opens = [0,0,0,0,0]
	spell_loadout.clear()
	endless_wave = 0
	endless_seconds = 0.0
	_prepare()
	_save_progress()
	last_message = "Prestige %d started."%prestige
	_refresh()

func _toggle_endless():
	if not _can_edit_progress() or not campaign_complete:
		return
	if _endless_active():
		endless_last = {"wave":endless_wave,"seconds":endless_seconds,"reason":"Exited"}
		endless_wave = 0
		stage = 10
	else:
		endless_wave = 1
		endless_seconds = 0.0
	_prepare()
	_save_progress()

func _open_skin_box():
	if not _can_edit_progress() or _endless_active():
		return
	var result = campaign.box(self)
	if result.is_empty():
		return
	last_message = "Skin box: "+str(result.skin.id)+(" (duplicate, 0.05 Shard refund)" if result.duplicate else " unlocked")
	_save_progress()
	_refresh()

func _preparation_snapshot() -> Dictionary:
	if mode != "prep" or sandbox or merchant_rules.stock.is_empty():
		return {}
	return {"stage":stage,"prestige":prestige,"endless":endless_wave,"coins":coins,"bonus":prep_bonus,"stock":merchant_rules.stock.duplicate(true),"spell_loadout":spell_loadout.duplicate(),"black":black_market.snapshot()}

func _restore_preparation(snapshot: Dictionary) -> bool:
	if snapshot.is_empty() or int(snapshot.get("stage",0)) != stage or int(snapshot.get("prestige",-1)) != prestige or int(snapshot.get("endless",-1)) != endless_wave:
		return false
	if not snapshot.get("stock",{}) is Dictionary or not snapshot.get("black",{}) is Dictionary or not snapshot.get("spell_loadout",[]) is Array:
		return false
	var black: Dictionary = snapshot.get("black",{})
	for key in ["offers","sold","units","modifiers"]:
		if black.has(key) and not black[key] is Array:
			return false
	for id in black.get("units",[]):
		if not heroes_by_id.has(id):
			return false
	var stock: Dictionary = snapshot.get("stock",{})
	if not stock.get("offers",[]) is Array:
		return false
	for key in ["tiers","flags","capacity","first_discount","first_used","bulk_used","rerolls","free","paid","serial"]:
		if not stock.has(key):
			return false
	var offers: Array = stock.get("offers",[])
	if not stock.tiers is Array or not stock.flags is Array:
		return false
	# JSON decodes numbers as floats; normalize before strict Array comparison.
	var restored_tiers = stock.tiers.map(func(t): return int(t))
	var expected_tiers = merchant_rules.stock.tiers.map(func(t): return int(t))
	if offers.size() != _slot_cap() or restored_tiers != expected_tiers or stock.flags != merchant_rules.stock.flags:
		return false
	var saved_coins = int(snapshot.get("coins",-1))
	if saved_coins < 0 or saved_coins > _coin_cap()+4:
		return false
	for o in offers:
		if not o is Dictionary:
			return false
		for key in ["type","pack","other","hero","qty","list_price","discount","sold","anchor","reserved","order"]:
			if not o.has(key):
				return false
		if not str(o.get("type","")) in ["standard","individual","double","triple","box","mixed"] or not int(o.get("pack",-1)) in restored_tiers or int(o.get("list_price",0)) < int(o.get("qty",1)):
			return false
		if o.get("sold",false) and int(o.get("order",0)) <= 0:
			return false
		if o.type=="mixed" and (not int(o.other) in restored_tiers or int(o.other)==int(o.pack)):
			return false
		if str(o.type) in ["individual","double","triple"] and not heroes_by_id.has(o.get("hero","")):
			return false
	var restored = stock.duplicate(true)
	restored.tiers = restored_tiers
	for key in ["capacity","rerolls","free","paid","serial"]:
		restored[key] = int(restored[key])
	for o in restored.offers:
		for key in ["pack","other","qty","list_price","discount","order"]:
			o[key] = int(o[key])
		if o.has("paid_price"):
			o.paid_price = int(o.paid_price)
	merchant_rules.stock = restored
	prep_bonus = clampi(int(snapshot.get("bonus",0)),0,4)
	black_market.restore(snapshot.get("black",{}))
	coins = saved_coins
	queue.clear()
	for o in offers:
		if o.sold:
			queue.append("offer")
	if not black_market.units.is_empty():
		queue.append("black")
	spell_loadout = snapshot.get("spell_loadout",[]).filter(func(key): return actions.SPELLS.has(key))
	_rebuild_shop()
	_refresh()
	return true

func _prepare(persist: bool = true):
	hud_clock = 0.0
	enemy_index_active = false
	hero_index_active = false
	enemy_index.rebuild([])
	hero_index.rebuild([])
	mode = "prep"
	if _endless_active():
		stage = int(campaign.wave(endless_wave).family)
	paused = false
	prep_bonus = 0 if sandbox else pending_bounty
	if not sandbox:
		pending_bounty = 0
	coins = _coin_cap()+prep_bonus
	slots_left = _slot_cap()
	tower_hp = _tower_max()
	queue.clear()
	heroes.clear()
	enemies.clear()
	shots.clear()
	traps.clear()
	hazards.clear()
	pending_hits.clear()
	totems.clear()
	boss_rules.reset()
	actions.reset()
	tower_cycles = 0
	boss_reward_pending = false
	enemy_zones.clear()
	wave_plan.clear()
	next_uid = 1
	necro_round_robin = 0
	elapsed = 0.0
	spawned = 0
	kills = 0
	earned = 0
	boss_spawned = false
	boss_wait = 0.0
	faction_spawned = 0
	faction_eligible = false
	scheduled_kills = 0
	black_market.reset()
	design_rules.reset()
	bounty_earned = 0
	_roll_shop()
	if not sandbox and black_pending:
		black_market.open_preview(rng)
		black_pending = false
	if not sandbox and pending_theft > 0:
		var floor_price = merchant_rules.price(merchant_rules.stock.offers[0])
		coins -= mini(pending_theft,maxi(0,coins-floor_price))
		pending_theft = 0
	last_message = "Purchase offers or queue test heroes."
	if persist:
		_save_progress()
	_refresh()

func _merchant_enabled() -> bool:
	return (not sandbox or test_merchant) and not black_market.active

func _black_preview_pressed():
	if mode != "prep":
		return
	if black_market.active:
		black_market.return_to_normal()
		_save_progress()
	elif sandbox and test_merchant and queue.is_empty():
		black_market.open_preview(rng)
	_refresh()

func _black_buy(index: int):
	var before = black_market.units.size()
	if black_market.buy_product(self,index,black_pack_picker.selected):
		if black_market.units.size() > before and not "black" in queue:
			queue.append("black")
		last_message = "Black Market purchase: "+str(black_market.offers[index])+"."
		_save_progress()
		_refresh()

func _roll_shop():
	var flags = owned+legacy_owned
	var tiers: Array = [0]
	for tier in gateways:
		tiers.append(int(tier)-1)
	if sandbox and test_merchant:
		tiers = [0,1,2,3,4]
		for id in progression.nodes:
			if id.begins_with("D-T") or id.begins_with("R-M"):
				flags.append(id)
		coins = 30
	merchant_rules.roll(tiers,6 if sandbox and test_merchant else _slot_cap(),flags,coins,commission)
	_rebuild_shop()

func _update_stock_after_progress(previous: Dictionary,id: String):
	# Combat upgrades must never refill a merchant or restore spent rerolls.
	var effect: Dictionary = progression.effects.get(id,{})
	if id=="gateway" or effect.get("kind") in ["slots","merchant"]:
		_roll_shop()
		merchant_rules.retain_usage(previous)
	else:
		merchant_rules.stock.flags = owned+legacy_owned
		_rebuild_shop()

func _rebuild_shop():
	for child in merchant_list.get_children():
		merchant_list.remove_child(child)
		child.queue_free()
	offer_buttons.clear()
	reserve_buttons.clear()
	for i in range(merchant_rules.stock.offers.size()):
		var line = HBoxContainer.new()
		merchant_list.add_child(line)
		var btn = _button(line,"",_buy_offer.bind(i))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer_buttons.append(btn)
		var reserve = _button(line,"Hold",_reserve_offer.bind(i))
		reserve_buttons.append(reserve)
	buy = offer_buttons[0]
	slots_left = merchant_rules.stock.offers.filter(func(o): return not o.sold).size()

func _toggle_merchant_test(on: bool):
	if mode != "prep":
		return
	test_merchant = on
	if sandbox:
		_prepare()

func _buy_pack():
	_buy_offer(0)

func _buy_offer(i: int):
	if mode != "prep" or not _merchant_enabled() or (campaign_complete and not sandbox and not _endless_active()):
		return
	var remaining = merchant_rules.buy(i,coins)
	if remaining < 0:
		return
	coins = remaining
	slots_left = merchant_rules.stock.offers.filter(func(o): return not o.sold).size()
	queue.append("offer")
	last_message = merchant_rules.label(merchant_rules.stock.offers[i])+" purchased."
	_save_progress()
	_refresh()

func _reserve_offer(i: int):
	if mode == "prep" and _merchant_enabled():
		merchant_rules.reserve(i)
		_save_progress()
		_refresh()

func _reroll_shop():
	if mode != "prep":
		return
	if black_market.active:
		_black_preview_pressed()
		return
	if not _merchant_enabled():
		return
	var remaining = merchant_rules.reroll(coins,queue.is_empty())
	if remaining >= 0:
		coins = remaining
		last_message = "Unsold, unreserved stock rerolled."
		_save_progress()
		_refresh()

func _skill_node(id: String) -> Dictionary:
	for n in catalog.skills.ordinary:
		if n.id == id:
			return n
	return {}

func _cost(node: Dictionary) -> int:
	return int(balance.skill.ordinaryCosts.get(node.id,node.cost))

func _active_upgrade_ids() -> Array:
	var result = owned+legacy_owned
	if sandbox:
		for id in test_spell_nodes:
			if not id in result:
				result.append(id)
	return result

func _sum(kind: String,key = null) -> float:
	return progression.sum(self,kind,key)

func _can_edit_progress() -> bool:
	return not sandbox and mode == "prep" and queue.is_empty() and black_market.sold.is_empty()

func _coin_cap() -> int:
	var cap = int(balance.economy.startingCoinMax)+int(_sum("coins"))
	for id in progression.gates:
		if progression.has(self,id):
			cap += int(balance.economy.coinsPerClassGate)
	for tier in range(1,6):
		if progression.tier_open(self,tier) and _owns("D-T%d-4"%tier) and run_kills >= int(catalog.design.killGoals[tier-1]):
			cap += 2
	return cap

func _slot_cap() -> int:
	return int(balance.economy.startingShopSlots)+int(_sum("slots"))+int(_owns("R-M01"))+int(_owns("R-M18"))

func _commission_changed(index: int):
	if not _can_edit_progress() or not _owns("D-T5-3"):
		return
	var selected = str(commission_picker.get_item_metadata(index))
	if selected==commission:
		return
	commission = selected
	merchant_rules.set_commission(commission)
	_rebuild_shop()
	_save_progress()
	_refresh()

func _purchase(id: String):
	var reason = progression.check(self,id)
	if reason != "":
		last_message = reason
		_refresh()
		return
	var cost = progression.cost(self,id)
	var previous_cap = _coin_cap()
	var previous_stock = merchant_rules.stock.duplicate(true)
	if id.begins_with("R-"):
		shards -= cost
		legacy_owned.append(id)
	else:
		renown -= cost
		owned.append(id)
	coins += _coin_cap()-previous_cap
	tower_hp = _tower_max()
	_update_stock_after_progress(previous_stock,id)
	_save_progress()
	last_message = "Unlocked "+str(progression.nodes[id].name)
	_refresh()
	_refresh_tree()

func _open_gateway(tier: int):
	if not progression.can_gateway(self,tier):
		return
	var previous_cap = _coin_cap()
	var previous_stock = merchant_rules.stock.duplicate(true)
	renown -= progression.gateway_cost(self,tier)
	gateways.append(tier+1)
	coins += _coin_cap()-previous_cap
	_update_stock_after_progress(previous_stock,"gateway")
	_save_progress()
	last_message = "Unlocked "+str(merchant.packs[tier].name)+" Pack"
	_refresh()
	_refresh_tree()

func _toggle_test(on: bool):
	if mode != "prep" or on==sandbox:
		return
	if on and not sandbox:
		campaign_stage_before_test = stage
		sandbox_preparation = _preparation_snapshot()
		test_stage_picker.select(stage-1)
	elif not on and sandbox:
		stage = campaign_stage_before_test
		test_spell_nodes.clear()
	sandbox = on
	if not on:
		test_merchant = false
		test_merchant_toggle.set_pressed_no_signal(false)
	spell_loadout.clear()
	_prepare(false)
	if not on:
		_restore_preparation(sandbox_preparation)
		_save_progress()

func _owns(id: String) -> bool:
	if progression.tick_active:
		return progression.cached_owned.has(id)
	return id in owned or id in legacy_owned or (sandbox and id in test_spell_nodes)

func _toggle_test_magic(on: bool):
	if mode != "prep":
		return
	test_spell_nodes.clear()
	if on:
		for i in range(1,14):
			test_spell_nodes.append("O-SP%02d"%i)
		for i in range(1,11):
			test_spell_nodes.append("O-TW%02d"%i)
	spell_loadout.clear()
	if sandbox:
		tower_hp = _tower_max()
	_refresh()

func _spell_pressed(key: String):
	if mode == "prep" and actions.known(self,key):
		if key in spell_loadout:
			spell_loadout.erase(key)
		else:
			var slots = 2 if _owns("O-SP11") else 1
			if spell_loadout.size() >= slots:
				spell_loadout.pop_front()
			spell_loadout.append(key)
	elif mode == "battle":
		actions.arm(self,key)
	if mode=="prep":
		_save_progress()
	_refresh()

func _tower_max() -> float:
	return float(balance.economy.startingTowerHP)*(1.0+_sum("towerHP"))

func _tower_tuning() -> Dictionary:
	return {"damage":float(balance.towerFire.damage)*(1.0+_sum("towerDamage"))+_sum("towerFlat"),"cooldown":float(balance.towerFire.cooldownSeconds)/(1.0+_sum("towerRate")),"pierce":int(_sum("pierce")),"splash":_sum("splash"),"twin":_sum("twin"),"overload":_sum("overload") > 0}

func _test_stage_changed(index: int):
	if sandbox and mode == "prep":
		stage = index+1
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
		if mode == "won" and not sandbox and not _endless_active() and not campaign_complete and stage < 10:
			stage += 1
		_prepare()
		return
	if mode != "prep" or queue.is_empty() or (campaign_complete and not sandbox and not _endless_active()):
		return
	var deployed = queue.filter(func(id): return id != "offer" and id != "black")
	deployed.append_array(black_market.units)
	black_market.begin(_tower_max())
	if not sandbox:
		black_market.commit_rewards(self)
	var result = merchant_rules.resolve([0,0,0,0,0] if sandbox else pity_ledger)
	deployed.append_array(result.heroes)
	if not sandbox:
		pity_ledger = result.pity
		for i in range(5):
			pack_opens[i] += result.opens[i]
	for i in range(deployed.size()):
		var id = _draw_pack() if deployed[i] == "pack" else deployed[i]
		if not heroes_by_id.has(id):
			continue
		if not sandbox and not id in discovered_heroes:
			discovered_heroes.append(id)
		var base: Dictionary = progression.base(self,heroes_by_id[id])
		base = black_market.apply_hero(self,base)
		var angle = TAU * float(i) / float(deployed.size())
		heroes.append(_new_actor(base,Vector2.from_angle(angle)*rng.randf_range(1.8,7.2)))
	design_rules.start_eggs(self)
	var protected = false if _endless_active() else (test_protected if sandbox else not stage in attempted_stages)
	wave_plan = _plan_wave(stage,_wave_slots(),_effective_prestige(),protected)
	faction_eligible = campaign.invasion(stage,_effective_prestige(),protected,endless_wave if _endless_active() else 0)
	attempt_start_renown = renown
	attempt_start_coins = coins
	scheduled_kills = 0
	if not sandbox and not stage in attempted_stages:
		attempted_stages.append(stage)
	mode = "battle"
	_save_progress()
	spawn_clock = 0.0
	shot_clock = _tower_tuning().cooldown
	var names: PackedStringArray = []
	for h in heroes:
		names.append(str(h.base.name))
	last_message = "Deployed: " + ", ".join(names)
	_refresh()

func _new_actor(base: Dictionary, p: Vector2) -> Dictionary:
	var actor = {"base":base,"p":p,"hp":float(base.hp),"cd":0.0,"charge":0.0,"uid":next_uid,"combo":0,"shield":0.0,"shield_until":0.0,"frenzy_until":0.0,"invisible_until":0.0,"blessing_until":0.0,"sanctuary_until":0.0,"sanctuary_tick":0.0,"bear_until":0.0,"beam_target":-1,"beam_time":0.0,"beam_clock":0.0,"summon":"","expires":INF}
	if balance.abilities.has(base.id):
		var spec: Dictionary = progression.special(self,base.id)
		if spec.trigger == "autoCharge":
			actor.charge = float(spec.get("chargeSeconds",balance.combat.specialChargeSeconds))*minf(1.0,1.0 if _owns("D-T5-4") else _sum("chargeStart"))
		actor.shield = float(base.hp)*_sum("startShield")
		actor.shield_until = INF if actor.shield > 0 else 0.0
	next_uid += 1
	return actor

func _spawn_summon(owner: Dictionary, kind: String, p: Vector2, cap: int, temporary: bool = false) -> Dictionary:
	var active = heroes.filter(func(h): return h.hp > 0 and h.summon == kind and h.get("owner",-1) == owner.uid and not h.get("temporary_army",false))
	if not temporary and active.size() >= cap:
		active[0].hp = 0.0
	var spec: Dictionary = progression.special(self,owner.base.id)
	var base: Dictionary = balance.summons[kind].duplicate(true)
	var lifetime = 0.0
	if kind == "hound":
		base.hp = spec.houndHealth
		base.damage = spec.houndDamage
		base.speed = spec.houndAttackSpeed
		base.walk = spec.houndWalkSpeed
		lifetime = float(spec.houndLifetimeSeconds)
	else:
		base.hp = spec.undeadHealth
		base.damage = spec.undeadDamage
		lifetime = float(spec.undeadLifetimeSeconds)
	base.hp = float(base.hp)*(1.0+_sum("summonAll")+_sum("summonHP",kind))
	base.damage = float(base.damage)*(1.0+_sum("summonAll")+_sum("summonDamage",kind))
	var counter = "hounds_summoned" if kind == "hound" else "undead_raised"
	if not temporary:
		owner[counter] = int(owner.get(counter,0))+1
	if not temporary and ((kind == "hound" and design_rules.has(self,"beastmaster",16) and owner[counter]%(2 if design_rules.has(self,"beastmaster",22) else 3)==0) or (kind=="undead" and design_rules.has(self,"necromancer",16) and owner[counter]%5==0)):
		base.hp += float(balance.summons[kind].hp)
		base.damage += float(balance.summons[kind].damage)
		base.name = "Alpha Hound" if kind == "hound" else "Death Knight"
	if kind=="undead":
		base.speed *= 1.0+_sum("summonRate","undead")
	var summon = _new_actor(base,p)
	summon.summon = kind
	summon.owner = owner.uid
	summon.owner_hero = owner.base.id
	summon.expires = elapsed+(15.0 if temporary else lifetime)
	summon.temporary_army = temporary
	summon.cd = 0.2
	heroes.append(summon)
	return summon

func _toggle_pause():
	if mode == "battle":
		paused = not paused
		_refresh()

func _abandon():
	if mode == "battle":
		_finish(false,false)

func _stage_data() -> Dictionary:
	return balance.stages[stage-1]

func _effective_prestige() -> int:
	return test_prestige if sandbox else prestige

func _signature_scale() -> float:
	return pow(1.08,_effective_prestige())*(float(campaign.wave(endless_wave).damage) if _endless_active() else 1.0)

func _scaled(stats: Dictionary, mutated: bool = false) -> Dictionary:
	var out = stats.duplicate(true)
	var mult = pow(1.08,_effective_prestige())*(2.0 if mutated else 1.0)
	var w = campaign.wave(endless_wave) if _endless_active() else {"hp":1.0,"damage":1.0,"speed":1.0}
	var rate = pow(1.02,_effective_prestige())*float(w.speed)
	out.hp = float(stats.hp)*mult*float(w.hp)*(1.5 if black_market.owns("Blood Moon") else 1.0)
	out.damage = float(stats.damage)*mult*float(w.damage)
	out.speed = float(stats.speed)*rate
	out.attackPeriod = float(stats.get("attackPeriod",1.0))/rate
	out.firstDelay = float(stats.get("firstDelay",0.65))/rate
	return out

func _spaced(pool: Array, count: int) -> Array:
	var result: Array = []
	var n = mini(count,pool.size())
	for i in range(n):
		result.append(pool[int(floor((i+0.5)*pool.size()/n))])
	return result

func _plan_wave(family: int,total: int,p: int,protected: bool) -> Array:
	var result: Array = []
	result.resize(total)
	result.fill("basic")
	if protected:
		return result
	var unlock = ceili(family/2.0)
	var share = minf(0.18,0.04+0.03*(p-unlock)) if p >= unlock else 0.0
	var quota = roundi(total*share)
	var opening = ceili(total*0.30)
	var surge = ceili(total*0.85)
	var mid: Array = range(opening,surge)
	var late: Array = range(surge,total)
	var mid_count = mini(mid.size(),roundi(quota*0.7))
	for index in _spaced(mid,mid_count)+_spaced(late,quota-mid_count):
		result[index] = "elite"
	var available: Array = []
	for i in range(total):
		if result[i] == "basic":
			available.append(i)
	for index in _spaced(available,maxi(0,p-3)):
		result[index] = "mutated"
	return result

func _spawn(boss: bool, kind: String = "basic") -> Dictionary:
	var raw: Dictionary = _stage_data().boss if boss else (_stage_data().elite if kind == "elite" else _stage_data().basic)
	var family = int(campaign.wave(endless_wave).boss) if boss and _endless_active() else stage
	if _endless_active():
		raw = campaign.boss_stats(self,family) if boss else campaign.normal_stats(self,stage,kind == "elite")
	elif boss and stage == 10:
		raw = raw.phases[0]
	var stats = _scaled(raw,kind == "mutated")
	var half = FIELD.size / SCALE / 2.0 - Vector2.ONE
	var p = Vector2.ZERO
	if rng.randf() < 0.55:
		p = Vector2(half.x * (-1 if rng.randf() < 0.5 else 1), rng.randf_range(-half.y, half.y))
	else:
		p = Vector2(rng.randf_range(-half.x, half.x), half.y * (-1 if rng.randf() < 0.5 else 1))
	if kind == "elite" and stage == 8:
		p = Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(2.6,4.2)
	var e = _make_enemy(stats,p,boss,kind)
	if boss:
		e.stage = family
		boss_rules.init(self,e)
		if _owns("R-G08"):
			for h in heroes:
				if h.hp > 0 and h.summon == "":
					early_upgrades.shield(self,h,float(h.base.hp)*0.15,5)
	return e

func _spawn_faction(index: int) -> Dictionary:
	var family = int(campaign.wave(endless_wave).boss) if _endless_active() else stage
	var stats = _scaled(campaign.legion(self,family,index))
	var e = _make_enemy(stats,Vector2(FIELD.size.x/SCALE/2.0-1.0,0),true,"boss")
	e.faction = true
	e.faction_index = index
	e.kind = "faction"
	e.stage = family
	e.first_shield = index == 0
	e.next_ability = elapsed+10.0
	return e

func _make_enemy(stats: Dictionary,p: Vector2,boss: bool,kind: String) -> Dictionary:
	var elite = kind == "elite"
	var generated = not kind in ["basic","elite","mutated","boss"]
	var delay = [10.0,6.0,INF,12.0,9.0,11.0,INF,INF,9.0,10.0][stage-1] if elite else (10.0 if stage == 9 else INF)
	var e = {"p":p,"hp":float(stats.hp),"max_hp":float(stats.hp),"damage":float(stats.damage),"speed":float(stats.speed),"period":float(stats.attackPeriod),"cd":float(stats.get("firstDelay",0.65)),"boss":boss,"uid":next_uid,"stage":stage,"kind":"boss" if boss else kind,"elite":elite,"mutated":kind == "mutated","generated":generated,"phase":1,"next_ability":elapsed+delay,"first_shield":stage == 5 and not boss and not elite and not generated,"ethereal":stage == 8 and not boss and not elite and not generated}
	next_uid += 1
	enemies.append(e)
	return e

func _spawn_generated(owner: Dictionary,raw: Dictionary,kind: String,offset: Vector2) -> Dictionary:
	var half = FIELD.size/SCALE/2.0-Vector2.ONE
	var e = _make_enemy(_scaled(raw),(Vector2(owner.p)+offset).clamp(-half,half),false,kind)
	e.owner = owner.uid
	e.stage = owner.stage
	return e

func _scheduled_kind(index: int) -> String:
	var kind: String = wave_plan[index] if index < wave_plan.size() else "basic"
	var cap = 2 if stage <= 4 else (3 if stage <= 8 else 4)
	if kind == "elite" and enemies.filter(func(e): return e.hp > 0 and e.get("elite",false)).size() >= cap:
		return "basic"
	return kind

func _interval() -> float:
	var w: Dictionary = balance.spawn.wavePhases
	var p = float(spawned) / maxf(1.0, float(_wave_slots())-1.0)
	if p < float(w.openingFraction):
		return _endless_interval(lerpf(float(w.openingStart),float(w.openingEnd),p/float(w.openingFraction)))
	if p < float(w.middleEndFraction):
		return _endless_interval(lerpf(float(w.openingEnd),float(w.middleEnd),(p-float(w.openingFraction))/(float(w.middleEndFraction)-float(w.openingFraction))))
	return _endless_interval(float(w.finalInterval))

func _endless_interval(value: float) -> float:
	return maxf(0.45,value*0.85) if _endless_active() else value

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

func _damage(e: Dictionary, amount: float, hero_id: String, owner: int = -1, kind: String = "direct") -> float:
	if e.hp <= 0 or amount <= 0:
		return 0.0
	if bool(e.get("ethereal",false)) and float(e.get("vulnerable_until",0.0)) <= elapsed:
		return 0.0
	if bool(e.get("first_shield",false)):
		e.first_shield = false
		return 0.0
	if int(e.get("stage",0)) == 10 and not e.boss and not e.get("elite",false) and not e.get("generated",false):
		var nearby = enemies.filter(func(a): return a != e and a.hp > 0 and int(a.get("stage",0)) == 10 and not a.boss and not a.get("elite",false) and not a.get("generated",false) and Vector2(a.p).distance_to(e.p) <= 1.7)
		amount *= 1.0-minf(0.4,0.1*nearby.size())*(0.75 if kind == "hunterBleed" and _owns("V2-HUN-01") else 1.0)
	if e.boss and hero_id != "" and _owns("O-5-G2"):
		amount *= 1.25
	amount *= 1.0+design_rules.mark_value(self,e,"amp")
	if float(e.get("bash_until",0))>elapsed:
		amount *= 1.25
	if hero_id != "" and hero_id != "priest" and float(e.get("priest_brand_until",0))>elapsed:
		amount *= 1.25 if design_rules.has(self,"priest",19) else 1.15
	var actual = minf(float(e.hp),amount)
	e.hp -= amount
	var spectral = owner>=0 and heroes.any(func(h): return h.uid==owner and h.summon=="spectral")
	e.last_hero = "" if spectral else hero_id
	e.last_owner = owner
	e.last_kind = "spectral" if spectral else kind
	if hero_id != "" and kind == "direct":
		var hits: Dictionary = e.get("direct_hits",{})
		hits[owner if owner >= 0 else hero_id] = elapsed
		e.direct_hits = hits
	return actual

func _nearby(origin: Vector2, radius: float) -> Array:
	var result: Array = []
	for e in (enemy_index.radius(origin,radius) if enemy_index_active else enemies):
		if e.hp > 0 and origin.distance_to(e.p) <= radius:
			result.append(e)
	result.sort_custom(func(a,b): return origin.distance_squared_to(a.p) < origin.distance_squared_to(b.p))
	return result

func _timed_damage(h: Dictionary,amount: float) -> float:
	return amount*(1.5 if _owns("O-4-G3") and (int(h.get("damaging_specials",0))+1)%5 == 0 else 1.0)*float(h.base.get("skin_multiplier",1.0))

func _hero_special(h: Dictionary, delta: float):
	var id: String = h.base.id
	if h.summon != "" or not balance.abilities.has(id) or balance.abilities[id].trigger != "autoCharge":
		return
	var spec: Dictionary = progression.special(self,id)
	var limit = float(spec.get("chargeSeconds",balance.combat.specialChargeSeconds))
	h.charge = minf(limit,h.charge+delta*(1.0+_sum("chargeRate",id)))
	if h.charge < limit:
		return
	var target = _hero_target(h)
	if target.is_empty() and not id in ["paladin","nun","priest"]:
		return
	if design_rules.special(self,h,target,spec):
		h.charge = 0.0
		h.casts = int(h.get("casts",0))+1
		last_message = str(h.base.name)+" cast "+str(spec.name)

func _allies_near(origin: Vector2, radius: float) -> Array:
	return heroes.filter(func(h): return h.hp > 0 and h.summon == "" and origin.distance_to(h.p) <= radius)

func _heal(h: Dictionary, amount: float) -> float:
	if h.hp <= 0:
		return 0.0
	var actual = minf(maxf(0.0,float(h.base.hp)-float(h.hp)),maxf(0.0,amount)*(1.25 if _owns("O-3-G2") and h.summon == "" else 1.0))
	h.hp += actual
	return actual

func _hit_hero(h: Dictionary, amount: float, linked: bool = false, source: Dictionary = {}):
	if h.hp <= 0 or amount <= 0 or float(h.get("rescue_until",0.0)) > elapsed:
		return
	amount = design_rules.incoming(self,h,amount,source)
	if float(h.get("aegis_guard_until",0))>elapsed:
		amount *= 0.75
	if float(h.shield_until)<=elapsed:
		h.shield = 0.0
		h.aegis_owner = -1
		h.bash_shield = false
	var absorbed = minf(float(h.shield),amount)
	h.shield -= absorbed
	if absorbed>0 and h.shield<=0:
		design_rules.shield_broken(self,h)
	var before = float(h.hp)
	h.hp = maxf(0.0,before-amount+absorbed)
	design_rules.after_hit(self,h,before,source)
	if h.hp<=0 and black_market.revive(h):
		last_message = "Phoenix Feather revived "+str(h.base.name)
	if h.hp<=0:
		if not sandbox and h.summon=="" and not source.is_empty() and source.get("elite",false) and int(source.get("stage",0))==3:
			pending_theft += 1
			_save_progress()
		actions.down(self,h,source)
	if not linked:
		boss_rules.share(self,h,maxf(0.0,before-float(h.hp)))

func _enemy_target(origin: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var distance = float(balance.combat.enemyHeroDetection)
	var candidates = hero_index.radius(origin,distance) if hero_index_active else heroes
	for h in candidates:
		if h.hp<=0 or float(h.invisible_until)>elapsed:
			continue
		var d = origin.distance_to(h.p)
		if d<distance:
			distance = d
			best = h
	return best

func _enemy_moved(e: Dictionary):
	if enemy_index_active:
		enemy_index.moved(e)

func _totem_target(origin: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var distance = INF
	for t in totems:
		var d = origin.distance_to(t.p)
		if t.hp > 0 and float(t.expires) > elapsed and d <= float(t.radius) and d < distance:
			best = t
			distance = d
	return best

func _hero_target(h: Dictionary) -> Dictionary:
	# A living target stays committed until death; do not abandon it just because another is nearer.
	var committed = int(h.get("target_uid",-1))
	if enemy_index_active:
		var target: Dictionary = enemy_index.lookup(committed)
		if not target.is_empty() and target.hp>0:
			return target
	else:
		for e in enemies:
			if int(e.get("uid",-2)) == committed and e.hp > 0:
				return e
	var best: Dictionary = {}
	var distance = float(balance.combat.acquisitionRange)
	for e in enemies:
		if e.hp <= 0 or (e.get("ethereal",false) and float(e.get("vulnerable_until",0.0)) <= elapsed):
			continue
		var d = Vector2(h.p).distance_to(e.p)
		if d < distance:
			best = e
			distance = d
	h.target_uid = int(best.get("uid",-1))
	return best

func _summon_target(h: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var score = INF
	var limit = FIELD.size.length()/SCALE/2.0
	for e in enemies:
		if e.hp <= 0:
			continue
		var distance = Vector2(h.p).distance_to(e.p)
		var rank = distance
		if h.summon == "hound" and float(e.get("beast_focus",0.0)) > elapsed:
			rank *= 0.35
		if distance <= limit and rank < score:
			score = rank
			best = e
	return best

func _beam(h: Dictionary, target: Dictionary, delta: float):
	if target.is_empty() or target.hp <= 0 or Vector2(h.p).distance_to(target.p) > float(h.base.range):
		h.beam_target = -1
		h.beam_time = 0.0
		h.beam_clock = 0.0
		return
	if h.beam_target != target.uid:
		h.beam_target = target.uid
		h.beam_time = 0.0
		h.beam_clock = 0.0
	var spec: Dictionary = progression.special(self,"necromancer")
	h.beam_time += delta
	h.beam_clock += delta
	var interval = float(spec.beamTickSeconds)
	var ticks = int(floor((float(h.beam_clock)+0.000001)/interval))
	if ticks > 0:
		h.beam_clock -= ticks*interval
		var mult = 1.0+(float(spec.beamMaxRampMultiplier)-1.0)*minf(1.0,float(h.beam_time)/float(spec.beamRampSeconds))
		var count = heroes.filter(func(a): return a.hp > 0 and a.summon == "undead" and a.get("owner",-1) == h.uid).size()
		var bonus = minf(0.5,count*0.1) if design_rules.has(self,"necromancer",12) else 0.0
		var elite = target.boss or target.get("elite",false)
		if elite and _owns("R-NEC-B"):
			mult *= 1.25
		if elite and h.beam_time >= float(spec.beamRampSeconds) and _owns("O-5-NE-A5"):
			mult *= 1.5
		_damage(target,float(h.base.damage)*float(h.base.speed)*interval*mini(ticks,8)*(mult+bonus),"necromancer",h.uid,"beam")

func _on_enemy_death(e: Dictionary):
	design_rules.death(self,e)
	if e.boss or bool(e.get("generated",false)):
		return
	if int(e.get("stage",0))==2 and not e.get("elite",false):
		enemy_zones.append({"p":e.p,"radius":1.0,"expires":elapsed+2.0,"dps":_signature_scale()})
	if e.get("last_kind","")=="spectral":
		return
	var necros = heroes.filter(func(h): return h.hp>0 and h.base.id=="necromancer" and h.summon=="")
	if necros.is_empty():
		return
	var owner: Dictionary = necros[necro_round_robin%necros.size()]
	var number = 1
	# Soul Harvest belongs to the living beam killer, not the round-robin recipient.
	if design_rules.has(self,"necromancer",23) and e.get("last_kind","")=="beam":
		for necro in necros:
			if necro.uid==int(e.get("last_owner",-1)):
				owner = necro
				number = 2
				break
	if number==1:
		necro_round_robin = (necro_round_robin+1)%necros.size()
	var cap = int(progression.special(self,"necromancer").undeadCapacity)
	for i in range(number):
		_spawn_summon(owner,"undead",e.p,cap)
	if design_rules.has(self,"necromancer",24) and owner.get("undead_raised",0)>=30 and not owner.get("army_called",false):
		owner.army_called = true
		for i in range(12):
			_spawn_summon(owner,"undead",e.p+Vector2.from_angle(i*TAU/12)*0.7,cap,true)

func _slow_at(p: Vector2) -> float:
	var mult = 1.0
	for trap in traps:
		if float(trap.until) > elapsed and p.distance_to(trap.p) <= float(trap.radius):
			mult = minf(mult,float(trap.slow))
	return minf(mult,actions.slow(self,p))

func _bleed(target: Dictionary, h: Dictionary):
	if target.hp <= 0:
		return
	var effects: Array = target.get("bleeds",[])
	var matches = effects.filter(func(b): return b.owner == h.uid)
	if matches.size() >= (3 if _owns("O-2-H-A3") else 1):
		matches.sort_custom(func(a,b): return a.left < b.left)
		effects.erase(matches[0])
	var duration = 3.75 if _owns("O-4-G2") else 3.0
	effects.append({"owner":h.uid,"left":duration,"clock":0.0,"damage":float(h.base.damage)*0.25*0.5/duration*(1.5 if _owns("O-2-H-A2") else 1.0)})
	target.bleeds = effects

func _basic_attack(h: Dictionary,target: Dictionary):
	if target.hp <= 0:
		return
	h.basic_count = int(h.get("basic_count",0))+1
	var id: String = h.base.id
	var damage = float(h.base.damage)
	if h.summon=="spectral":
		# Copies perform simple attacks only; never invoke class effects or credit class kills.
		_damage(target,damage,"",h.uid,"spectral")
		h.cd = 1.0/maxf(0.01,float(h.base.speed))
		return
	if h.summon=="young_dragon":
		_damage(target,damage,"dragonkin",int(h.owner),"summon_young_dragon")
		early_upgrades.status(self,target,h,"burn",damage*(0.5 if design_rules.has(self,"dragonkin",18) else 0.25),4)
		h.cd = 1.0
		return
	if h.summon == "hound" or h.summon == "undead":
		var owner = early_upgrades.actor(self,int(h.owner))
		if h.summon == "hound":
			if h.get("whip_boost",false):
				h.whip_boost = false
				damage *= 2.0 if design_rules.has(self,"beastmaster",15) else 1.5
			if design_rules.has(self,"beastmaster",20) and rng.randf()<0.25:
				damage *= 2.0
		var actual = _damage(target,damage,h.owner_hero,int(h.owner),"summon_"+str(h.summon))
		if h.summon=="hound" and not owner.is_empty() and design_rules.has(self,"beastmaster",12):
			_heal(owner,actual*0.1)
		h.cd = 1.0/maxf(0.01,float(h.base.speed))
		return
	var bonus = 0.0
	if _owns("R-G06") and h.summon=="":
		var classes: Dictionary = {}
		for a in heroes:
			if a.hp>0 and a.summon=="":
				classes[a.base.id] = true
		if classes.size()>=3:
			bonus += 0.15
	if target.boss or target.get("elite",false):
		bonus += _sum("eliteBoss",id)+(0.25 if id=="hunter" else 0.0)
	if h.invisible_until>elapsed:
		bonus += _sum("smokeDamage",id)
	damage *= 1.0+bonus
	if h.blessing_until>elapsed:
		damage *= 1.0+float(progression.special(self,"priest").blessingDamageBonus)
	design_rules.basic(self,h,target,damage)
	var rate = float(h.base.speed)
	if h.blessing_until>elapsed and design_rules.has(self,"priest",12):
		rate *= 1.25 if design_rules.has(self,"priest",18) else 1.15
	if id=="druid" and h.bear_until>elapsed:
		rate *= 0.8/0.65
	if id=="barbarian" and h.frenzy_until>elapsed:
		rate *= float(progression.special(self,"barbarian").frenzyAttackSpeedMultiplier)
	if h.get("werewolf",false) or h.get("demon",false):
		rate *= 1.5
	if float(h.get("enlightened_until",0))>elapsed:
		rate *= 2.0
	h.cd = 1.0/maxf(0.01,rate)

func _step_effects(delta: float):
	early_upgrades.tick(self,delta)
	# Delayed hits retain source credit even if their caster has died.
	for i in range(pending_hits.size()-1,-1,-1):
		var hit: Dictionary = pending_hits[i]
		if float(hit.at) <= elapsed:
			var caster = early_upgrades.actor(self,int(hit.get("owner",-1)))
			if hit.hero != "priest" or (not caster.is_empty() and float(caster.get("root_until",0)) <= elapsed and float(caster.get("control_until",0)) <= elapsed):
				if hit.hero == "priest" and design_rules.has(self,"priest",11):
					hit.target.priest_brand_until = elapsed+3.0
				var mult = 1.0
				_damage(hit.target,float(hit.damage)*mult,hit.hero,int(hit.get("owner",-1)))
			pending_hits.remove_at(i)
	for e in enemies:
		var bleed_counts: Dictionary = {}
		for stack in e.get("bleeds",[]):
			bleed_counts[stack.owner] = int(bleed_counts.get(stack.owner,0))+1
		for b in e.get("bleeds",[]):
			var active = minf(delta,float(b.left))
			b.left -= active
			b.clock += active
			while float(b.clock)+0.000001 >= 0.5:
				b.clock -= 0.5
				var mult = (1.25 if _owns("O-2-H-A4") and int(bleed_counts.get(b.owner,0)) >= 3 else 1.0)*(1.25 if _owns("R-HUN-B") and e.boss else 1.0)
				if _owns("O-2-H-B5") and traps.any(func(t): return t.get("owner",-1) == b.owner and Vector2(t.p).distance_to(e.p) <= t.radius):
					mult *= 1.5
				_damage(e,float(b.damage)*mult,"hunter",b.owner,"hunterBleed")
		e.bleeds = e.get("bleeds",[]).filter(func(b): return float(b.left) > 0.000001)
	var patches: Dictionary = {}
	for zone in hazards:
		var active = minf(delta,float(zone.left))
		zone.left -= active
		for e in _nearby(zone.p,float(zone.radius)):
			var key = str(e.get("uid",e.p))+":"+str(zone.get("owner",zone.hero))
			var amount = float(zone.dps)*active
			if not patches.has(key) or amount > float(patches[key].amount):
				patches[key] = {"target":e,"zone":zone,"amount":amount}
	for record in patches.values():
		_damage(record.target,float(record.amount),record.zone.hero,int(record.zone.get("owner",-1)),"status")
		if record.target.hp <= 0 and record.zone.get("no_doom",false):
			record.target.no_doom_proc = true
	hazards = hazards.filter(func(z): return float(z.left) > 0.000001)
	traps = traps.filter(func(t): return float(t.until) > elapsed)
	if _owns("O-2-H-B3"):
		for t in traps:
			var owner = early_upgrades.actor(self,int(t.get("owner",-1)))
			if owner.is_empty():
				continue
			for e in _nearby(t.p,float(t.radius)):
				var key = e.get("uid",e.p)
				if not key in t.seen:
					t.seen.append(key)
					_bleed(e,owner)
	design_rules.tick(self,delta)

func _enemy_special(e: Dictionary,delta: float) -> bool:
	if e.get("generated",false):
		if float(e.get("expires",INF)) <= elapsed:
			e.expired = true
			e.hp = 0.0
			return true
		return e.kind == "decoy"
	if e.get("faction",false):
		return campaign.faction_step(self,e)
	if e.boss:
		return boss_rules.step(self,e)
	var family = int(e.stage)
	if not e.elite:
		if family == 9:
			if float(e.get("ritual_at",0.0)) > 0:
				if elapsed >= float(e.ritual_at):
					e.ritual_at = 0.0
					e.ritual_until = elapsed+4.0
					e.next_ability = elapsed+10.0
				return true
			if elapsed >= float(e.next_ability):
				e.ritual_at = elapsed+1.0
				return true
		return false
	if family == 4:
		if Vector2(e.p).length() <= 2.1:
			if float(e.get("bomb_at",0.0)) == 0 and elapsed >= float(e.next_ability):
				e.bomb_at = elapsed+4.0
			if float(e.get("bomb_at",0.0)) > 0 and elapsed >= float(e.bomb_at):
				e.bomb_at = 0.0
				e.next_ability = elapsed+12.0
				_tower_hit(12.0*_signature_scale())
		else:
			e.p = Vector2(e.p).move_toward(Vector2.ZERO,float(e.speed)*delta)
		return true
	if family == 8:
		return true
	if elapsed < float(e.next_ability):
		return false
	var living = heroes.filter(func(h): return h.hp > 0 and h.summon == "")
	var target: Dictionary = {} if living.is_empty() else living[rng.randi_range(0,living.size()-1)]
	match family:
		1:
			var live = enemies.filter(func(a): return a.hp > 0 and a.get("kind","") == "decoy" and a.get("owner",-1) == e.uid).size()
			for i in range(mini(2,maxi(0,4-live))):
				var child = _spawn_generated(e,{"hp":3,"damage":0,"speed":0,"attackPeriod":1},"decoy",Vector2(-0.9 if i == 0 else 0.9,0.6))
				child.expires = elapsed+6.0
			e.next_ability = elapsed+10.0
		2:
			for a in enemies:
				if a != e and a.hp > 0 and not a.boss and not a.elite and not a.generated and Vector2(a.p).distance_to(e.p) <= 2.4:
					a.hp = minf(float(a.max_hp),float(a.hp)+3.0*_signature_scale())
			e.next_ability = elapsed+6.0
		5:
			if not target.is_empty():
				enemy_zones.append({"p":target.p,"radius":1.25,"expires":elapsed+4.0,"dps":_signature_scale()})
			e.next_ability = elapsed+9.0
		6:
			if not target.is_empty():
				target.control_until = elapsed+3.0
				target.control_angle = rng.randf()*TAU
			e.next_ability = elapsed+11.0
		9:
			if not target.is_empty():
				e.p = Vector2(target.p)+Vector2(0.8,0.5)
				_hit_hero(target,float(e.damage)+7.0*_signature_scale())
			e.next_ability = elapsed+9.0
		10:
			if float(e.get("teleport_at",0.0)) == 0:
				e.teleport_at = elapsed+0.8
				e.teleport_hero = target.get("uid",-1)
			elif elapsed >= float(e.teleport_at):
				for h in living:
					if h.uid == e.teleport_hero:
						var half = FIELD.size/SCALE/2.0-Vector2.ONE
						h.p = Vector2(rng.randf_range(-half.x,half.x),rng.randf_range(-half.y,half.y))
						if Vector2(h.p).length() < 2.0:
							h.p = Vector2(2.0,0.0)
						if hero_index_active:
							hero_index.moved(h)
				e.teleport_at = 0.0
				e.next_ability = elapsed+10.0
		_:
			e.next_ability = INF
	return false

func _resolve_deaths():
	# Transform before reward processing, even on a lethal hit.
	for e in enemies.duplicate():
		if e.boss and not e.get("faction",false) and int(e.get("stage",stage)) == 1 and e.hp <= float(e.max_hp)*0.5 and not boss_reward_pending:
			boss_reward_pending = true
			enemies.erase(e)
			for i in range(4):
				_spawn_generated(e,balance.stages[0].basic,"king-split",Vector2.from_angle(TAU*i/4.0+0.4)*1.25)
			break
	for e in enemies.duplicate():
		if e.hp > 0:
			continue
		if e.boss and not e.get("faction",false) and int(e.get("stage",stage)) == 10 and int(e.get("phase",1)) < 3:
			e.phase += 1
			# No queued direct hits or target-specific control survive rebirth.
			pending_hits = pending_hits.filter(func(hit): return hit.target.uid != e.uid)
			for key in ["stun","bash_until","weak_until","weak_amount","priest_brand_until","beast_focus","ritual_until","ritual_at","vulnerable_until"]:
				e.erase(key)
			for h in heroes:
				if h.beam_target==e.uid:
					_beam(h,{},0.0)
			var stats = _scaled(campaign.boss_stats(self,10,int(e.phase)) if _endless_active() else balance.stages[9].boss.phases[int(e.phase)-1])
			e.hp = stats.hp
			e.max_hp = stats.hp
			e.damage = stats.damage
			e.speed = stats.speed
			e.period = stats.attackPeriod
			e.cd = 0.5
			e.last_hero = ""
			e.last_owner = -1
			e.last_kind = ""
			e.bleeds = []
			e.statuses = []
			e.direct_hits = {}
			e.no_burn_burst = false
			e.no_bleed_burst = false
			e.doom_marks = []
			e.bounty_marks = []
			e.no_doom_proc = false
			boss_rules.init(self,e)
			continue
		if e.get("faction",false):
			if not sandbox:
				shards += 1.0
			_reward(2+(1 if _owns("R-E10") else 0))
			enemies.erase(e)
			continue
		if e.boss:
			boss_rules.die(self,e)
		if e.get("kind","") == "decoy" and not e.get("expired",false):
			for h in _allies_near(e.p,1.2):
				_hit_hero(h,1.5*_signature_scale())
		if e.get("elite",false) and int(e.get("stage",0)) == 8:
			for i in range(3):
				_spawn_generated(e,{"hp":6,"damage":2,"speed":1.2,"attackPeriod":1},"skeleton",Vector2.from_angle(TAU*i/3.0))
		if not e.get("expired",false):
			_on_enemy_death(e)
		if not e.get("generated",false):
			kills += 1
			if not e.boss:
				scheduled_kills += 1
			if not sandbox and (e.get("mutated",false) or (e.boss and _endless_active())):
				shards += 1.0
			if not sandbox and not e.boss and e.get("last_hero","") != "" and heroes_by_id.has(e.last_hero):
				var id = e.last_hero
				var goal = int(catalog.skills.gateGoals.get(id,999999))
				class_kills[id] = int(class_kills.get(id,0))+1
				if int(class_kills[id]) == goal and _owns("R-E07"):
					_reward(1)
			var multiplier = int(balance.economy.renownBossMultiplier) if e.boss else (int(balance.economy.get("renownEliteMultiplier",2)) if e.get("elite",false) else 1)
			_income_reward(int(balance.economy.renownByStage[stage-1])*multiplier)
			if not sandbox and not e.boss and _owns("O-4-G4"):
				knowledge_remainder += 1
				if knowledge_remainder >= 15:
					knowledge_remainder -= 15
					_reward(5)
				_save_progress()
		enemies.erase(e)

func _physics_process(delta):
	if mode != "battle" or paused:
		return
	progression.begin_tick(self)
	in_combat_tick = true
	_simulate_tick(delta)
	in_combat_tick = false
	progression.end_tick()
	enemy_index_active = false
	hero_index_active = false
	if save_dirty:
		_flush_progress()
	if not simulation_mode:
		queue_redraw()
		if mode=="battle":
			hud_clock -= delta
			if hud_clock<=0.0:
				hud_clock = 0.1
				_refresh_combat_hud()

func _simulate_tick(delta):
	elapsed += delta
	actions.tick(self,delta)
	boss_rules.tick(self,delta)
	for zone in enemy_zones:
		var active = clampf(float(zone.expires)-(elapsed-delta),0.0,delta)
		for h in heroes:
			if h.hp > 0 and Vector2(h.p).distance_to(zone.p) <= float(zone.radius):
				_hit_hero(h,float(zone.dps)*active)
	enemy_zones = enemy_zones.filter(func(z): return float(z.expires) > elapsed)
	totems = totems.filter(func(t): return t.hp > 0 and float(t.expires) > elapsed)
	for h in heroes:
		if h.summon != "" and float(h.expires) <= elapsed:
			if h.hp > 0 and h.summon == "undead" and _owns("R-NEC-D"):
				var owner = early_upgrades.actor(self,int(h.owner))
				if not owner.is_empty() and early_upgrades.cooldown(self,owner,"last_undead_expiry",1):
					_heal(owner,float(owner.base.hp)*0.03)
			h.hp = 0.0
	heroes = heroes.filter(func(h): return h.summon == "" or h.hp > 0)
	_step_effects(delta)
	var slots = _wave_slots()
	if spawned < slots:
		spawn_clock -= delta
		if spawn_clock <= 0.0:
			_spawn(false,_scheduled_kind(spawned))
			spawned += 1
			spawn_clock += _interval()
	elif enemies.is_empty() and not boss_spawned:
		boss_wait += delta
		if boss_wait >= float(balance.spawn.bossClearDelay):
			boss_wait = 0.0
			if faction_eligible and faction_spawned < 3:
				_spawn_faction(faction_spawned)
				faction_spawned += 1
			elif _endless_active() and int(campaign.wave(endless_wave).boss) == 0:
				_finish(true)
				return
			else:
				_spawn(true)
				boss_spawned = true
	enemy_index.rebuild(enemies)
	enemy_index_active = true
	# Snapshot only the count: newly summoned actors begin acting next tick, as before.
	var hero_count = heroes.size()
	for i in range(hero_count):
		var h: Dictionary = heroes[i]
		if h.hp <= 0:
			continue
		if float(h.get("root_until",0.0)) > elapsed:
			continue
		if float(h.get("control_until",0.0)) > elapsed:
			var half = FIELD.size/SCALE/2.0-Vector2.ONE
			h.p = (Vector2(h.p)+Vector2.from_angle(float(h.control_angle))*float(h.base.walk)*delta).clamp(-half,half)
			continue
		_hero_special(h,delta)
		h.cd = maxf(0.0,h.cd-delta)
		var target = _summon_target(h) if h.summon != "" else _hero_target(h)
		if target.is_empty():
			if h.base.id == "necromancer" and h.summon=="":
				_beam(h,{},delta)
			continue
		var distance = h.p.distance_to(target.p)
		var bear = h.base.id == "druid" and float(h.bear_until) > elapsed
		var reach = 1.3 if bear else float(h.base.range)
		if target.boss and (bear or float(h.base.range) <= 2.15):
			reach += 0.4
		if distance > reach:
			h.p = h.p.move_toward(target.p,float(h.base.walk)*delta)
			if h.base.id == "necromancer" and h.summon=="":
				_beam(h,{},delta)
		elif h.base.id == "necromancer" and h.summon=="":
			_beam(h,target,delta)
		elif h.cd <= 0.0:
			_basic_attack(h,target)
	enemy_index_active = false
	hero_index.rebuild(heroes)
	hero_index_active = true
	var enemy_count = enemies.size()
	for i in range(enemy_count):
		var e: Dictionary = enemies[i]
		if e.hp <= 0 or int(e.get("capturing",0)) > 0:
			continue
		if float(e.get("stun",0.0)) > 0:
			e.stun = maxf(0.0,float(e.stun)-delta)
			continue
		if _enemy_special(e,delta):
			continue
		var totem = _totem_target(e.p)
		var target = totem if not totem.is_empty() else _enemy_target(e.p)
		var goal = Vector2.ZERO if target.is_empty() else Vector2(target.p)
		var reach = 1.1 if target.is_empty() else 0.75
		if not target.is_empty() and totem.is_empty() and not e.boss and not e.elite and not e.generated:
			if e.stage == 4:
				reach = 3.0
			elif e.stage == 7:
				reach = 3.5
			elif e.stage == 6 and float(e.get("dash_ready",0.0)) <= elapsed and e.p.distance_to(goal) > reach and e.p.distance_to(goal) <= 2.5:
				e.p = e.p.move_toward(goal,minf(2.0,e.p.distance_to(goal)-reach+0.02))
				e.dash_ready = elapsed+5.0
				_hit_hero(target,float(e.damage),false,e)
				e.cd = e.period
				continue
		if e.p.distance_to(goal) > reach:
			if e.stage != 1 or e.boss or e.elite or fmod(elapsed+int(e.uid)*0.17,0.8) < 0.36:
				var hop = 0.8/0.36 if e.stage == 1 and not e.boss and not e.elite else 1.0
				e.p = e.p.move_toward(goal,float(e.speed)*delta*minf(_slow_at(e.p),1.0-design_rules.mark_value(self,e,"slow"))*hop)
		else:
			e.cd -= delta
			if e.get("ethereal",false) and e.cd <= 0.25:
				e.vulnerable_until = elapsed+0.25
			if e.cd <= 0.0:
				if e.get("ethereal",false):
					e.vulnerable_until = elapsed+1.05
				var amount = float(e.damage)*(1.0-float(e.get("weak_amount",0.15)) if float(e.get("weak_until",0.0))>elapsed else 1.0)*(1.5 if float(e.get("ritual_until",0.0)) > elapsed else 1.0)
				if target.is_empty():
					_tower_hit(amount)
				elif not totem.is_empty():
					design_rules.hit_totem(self,totem,amount)
				else:
					_hit_hero(target,amount,false,e)
				e.cd += float(e.period)
	hero_index_active = false
	# Enemy movement has finished; rebuild before projectile collision queries.
	if not shots.is_empty() or shot_clock<=delta:
		enemy_index.rebuild(enemies)
		enemy_index_active = true
	_step_tower(delta)
	enemy_index_active = false
	_resolve_deaths()
	if tower_hp <= 0.0:
		_finish(false)
	elif boss_spawned and enemies.is_empty():
		if boss_reward_pending:
			boss_reward_pending = false
			kills += 1
			_income_reward(int(balance.economy.renownByStage[stage-1])*int(balance.economy.renownBossMultiplier))
			if not sandbox and _endless_active():
				shards += 1.0
		_finish(true)

func _fire_tower():
	var t = _tower_tuning()
	tower_cycles += 1
	var damage = float(t.damage)*(2.0 if t.overload and tower_cycles%5 == 0 else 1.0)
	var direction = aim.normalized()
	var offsets = [0.0,0.22] if float(t.twin) > 0 else [0.0]
	for offset in offsets:
		shots.append({"p":direction*0.95+direction.orthogonal()*float(offset),"v":direction*float(balance.towerFire.projectileSpeed),"damage":damage*(1.0 if offset == 0.0 else float(t.twin)),"remaining":int(t.pierce)+1,"splash":t.splash,"hits":[],"splash_hits":[]})

func _step_tower(delta: float):
	shot_clock -= delta
	while shot_clock <= 0.0:
		_fire_tower()
		shot_clock += float(_tower_tuning().cooldown)
	for shot in shots.duplicate():
		var origin = Vector2(shot.p)
		var next = origin+Vector2(shot.v)*delta
		var segment = next-origin
		var chosen: Dictionary = {}
		var nearest = INF
		var margin = float(balance.towerFire.projectileRadius)+0.75
		var bounds = Rect2(origin,Vector2.ZERO).expand(next).grow(margin)
		var candidates = enemy_index.query(bounds) if enemy_index_active else enemies
		var segment_sq = maxf(0.000001,segment.length_squared())
		for e in candidates:
			if e.hp <= 0 or int(e.get("uid",-1)) in shot.hits:
				continue
			var fraction = clampf((Vector2(e.p)-origin).dot(segment)/segment_sq,0.0,1.0)
			var radius = 0.75 if e.boss else (0.48 if e.get("elite",false) else 0.35)
			if Vector2(e.p).distance_to(origin+segment*fraction) <= float(balance.towerFire.projectileRadius)+radius and fraction < nearest:
				nearest = fraction
				chosen = e
		if not chosen.is_empty():
			shot.hits.append(chosen.uid)
			_damage(chosen,float(shot.damage),"")
			if float(shot.splash) > 0:
				for e in _nearby(chosen.p,0.9):
					if e.uid != chosen.uid and not e.uid in shot.splash_hits:
						shot.splash_hits.append(e.uid)
						_damage(e,float(shot.damage)*float(shot.splash),"")
			shot.remaining -= 1
			# Retain the untraversed segment for the next piercing step.
			shot.p = origin+segment*nearest
		else:
			shot.p = next
		if int(shot.remaining) <= 0 or not FIELD.grow(SCALE).has_point(_screen(shot.p)):
			shots.erase(shot)

func _tower_hit(amount: float):
	amount = black_market.absorb(amount)
	tower_hp = maxf(0.0,tower_hp-maxf(0.0,amount))

func _income_reward(amount: int):
	var total = float(amount)*(1.0+_sum("income"))*(2.0 if black_market.owns("Blood Moon") else 1.0)+renown_carry
	var gain = int(floor(total+0.000001))
	if not sandbox:
		renown_carry = total-gain
	_reward(gain)

func _reward(amount: int):
	earned += amount
	if not sandbox:
		renown += amount
		_save_progress()

func _finish(won: bool,resolved: bool = true):
	if mode != "battle":
		return
	mode = "won" if won else "lost"
	paused = false
	var topup = 0
	if resolved and not sandbox:
		var bonus = 0
		if won and not _endless_active() and _owns("R-E11"):
			bonus = mini(2,int(floor(attempt_start_coins/2.0)))
		var minimum = int(balance.economy.renownByStage[stage-1])*int(balance.economy.renownMinimumMultiplier)
		topup = maxi(0,minimum-earned-bonus)
		run_kills += scheduled_kills
		pending_bounty = bounty_earned
		black_pending = prestige>=3 and design_rules.has(self,"hunter",24) and bounty_earned>=design_rules.bounty_cap(self) and design_rules.bounty_cap(self)>0
		# Commit the entire result together, after stage and Endless updates.
		earned += bonus+topup
		renown += bonus+topup
	if not sandbox:
		if _endless_active():
			endless_seconds += elapsed
			if won:
				endless_best = maxi(endless_best,endless_wave)
				endless_wave += 1
			else:
				endless_last = {"wave":endless_wave,"seconds":endless_seconds,"reason":"Tower defeated" if resolved else "Abandoned"}
				endless_wave = 0
				stage = 10
		elif won:
			if not stage in run_clears:
				run_clears.append(stage)
			run_highest = maxi(run_highest,stage)
			if stage == 10:
				campaign_complete = true
		_save_progress()
	last_message = ("Stage cleared." if won else ("Attempt ended." if resolved else "Attempt abandoned."))+" Earned "+str(earned)+" Renown (including "+str(topup)+" top-up)."
	_refresh()

func _screen(world: Vector2) -> Vector2:
	return FIELD.get_center()+world*SCALE

func _unhandled_input(event):
	if mode != "battle" or paused:
		return
	var p = Vector2.ZERO
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
		p = event.position
	else:
		return
	if not FIELD.has_point(p):
		return
	var pressed = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch",true))
	if pressed and actions.pointer(self,(p-FIELD.get_center())/SCALE):
		get_viewport().set_input_as_handled()
		_refresh()
		return
	if actions.armed == "" and p.distance_to(FIELD.get_center()) > 1:
		aim = (p-FIELD.get_center()).normalized()

func _refresh_combat_hud():
	status.text = "Tower %d / %d HP   |   Renown earned %d   |   %d defeated" % [ceil(tower_hp),ceil(_tower_max()),earned,kills]
	message.text = ("SAVE FAILED — previous save retained. " if save_failed else "")+last_message
	for key in spell_buttons:
		var equipped = key in actions.loadout(self)
		var left = maxf(0.0,float(actions.ready_at.get(key,0.0))-elapsed)
		spell_buttons[key].text = str(key).capitalize()+(" [armed]" if actions.armed==key else (" %.1fs"%left if left>0 else ""))
		spell_buttons[key].disabled = not actions.known(self,key) or paused or not equipped or left>0.000001
	native_ui.refresh_battle_hud()

func _refresh():
	if simulation_mode:
		return
	status.text = "Stage %02d / 10   |   Coins %d   |   Renown %d   |   Tower %d HP   |   %d defeated" % [stage,coins,renown,ceil(tower_hp),kills]
	message.text = ("SAVE FAILED — previous save retained. " if save_failed else "")+("Campaign cleared. " if campaign_complete and not sandbox else "")+last_message
	prestige_button.text = "Prestige (+%d Shards)"%_prestige_payout()
	prestige_button.disabled = not _can_edit_progress() or run_highest == 0
	endless_button.text = "Exit Endless · wave %d"%endless_wave if _endless_active() else "Enter Endless · best %d"%endless_best
	endless_button.disabled = not _can_edit_progress() or not campaign_complete
	skin_button.text = "Skin box · %.2f Shards · %d owned"%[shards,owned_skins.size()]
	skin_button.disabled = not _can_edit_progress() or prestige < 3 or shards < 1.0 or discovered_heroes.is_empty() or _endless_active()
	if _endless_active():
		status.text = "Endless wave %d · Coins %d · Renown %d · Tower %d HP"%[endless_wave,coins,renown,ceil(tower_hp)]
	for i in range(offer_buttons.size()):
		var o: Dictionary = merchant_rules.stock.offers[i]
		var cost = merchant_rules.price(o)
		offer_buttons[i].text = merchant_rules.label(o)+(" [Sold]" if o.sold else " · "+str(cost)+"c")
		offer_buttons[i].disabled = mode != "prep" or not _merchant_enabled() or (campaign_complete and not sandbox and not _endless_active()) or o.sold or coins < cost
		reserve_buttons[i].visible = "D-T2-3" in merchant_rules.stock.flags
		reserve_buttons[i].text = "Held" if o.reserved else "Hold"
		reserve_buttons[i].disabled = mode != "prep" or not _merchant_enabled() or o.sold or o.anchor != ""
	reroll_button.disabled = mode != "prep" or (not black_market.active and (not _merchant_enabled() or not merchant_rules.can_reroll(coins,queue.is_empty())))
	reroll_button.text = "Return to ordinary shop" if black_market.active else "Reroll (%d free / %d paid)"%[merchant_rules.stock.free,merchant_rules.stock.paid]
	commission_picker.visible = _owns("D-T5-3") and not sandbox
	commission_picker.disabled = not _can_edit_progress()
	if commission_picker.visible:
		commission_picker.clear()
		commission_picker.add_item("No commission")
		commission_picker.set_item_metadata(0,"")
		for id in discovered_heroes:
			commission_picker.add_item(str(heroes_by_id[id].name))
			var i = commission_picker.item_count-1
			commission_picker.set_item_metadata(i,id)
			if commission == id:
				commission_picker.select(i)
	test_merchant_toggle.disabled = mode != "prep" or not sandbox
	black_preview_button.visible = black_market.active or (sandbox and test_merchant)
	black_preview_button.disabled = mode != "prep" or (not queue.is_empty() and not black_market.active) or black_market.returned
	black_preview_button.text = "Return to normal merchant" if black_market.active else "Preview Black Market"
	black_preview_label.visible = black_market.active or black_market.returned
	black_preview_label.text = "BLACK MARKET — provisional pricing\nModifiers: "+", ".join(PackedStringArray(black_market.modifiers))+"\nQueued Shards: "+str(black_market.preview_shards)
	black_pack_picker.visible = black_market.active
	black_pack_picker.disabled = mode != "prep"
	for tier in range(black_pack_picker.item_count):
		black_pack_picker.set_item_disabled(tier,not tier in merchant_rules.stock.tiers)
	for i in range(black_product_buttons.size()):
		var button: Button = black_product_buttons[i]
		button.visible = black_market.active and i < black_market.offers.size()
		button.disabled = mode != "prep" or not black_market.can_buy(self,i,black_pack_picker.selected)
		if i < black_market.offers.size():
			button.text = str(black_market.offers[i])+(" [Sold]" if i in black_market.sold else " · "+str(black_market.price(self,i,black_pack_picker.selected))+"c")
	for id in upgrade_buttons:
		var node = _skill_node(id)
		upgrade_buttons[id].disabled = progression.check(self,id) != ""
	start.disabled = mode == "battle" or (mode == "prep" and (queue.is_empty() or (campaign_complete and not sandbox and not _endless_active())))
	start.text = "Continue" if mode == "won" or mode == "lost" else "Start attempt"
	pause_button.disabled = mode != "battle"
	pause_button.text = "Resume" if paused else "Pause"
	test_toggle.disabled = mode != "prep"
	for key in spell_buttons:
		var equipped = key in actions.loadout(self)
		var left = maxf(0.0,float(actions.ready_at.get(key,0.0))-elapsed)
		spell_buttons[key].text = str(key).capitalize()+(" [armed]" if actions.armed == key else (" [equipped]" if equipped and mode == "prep" else (" %.1fs"%left if left > 0 else "")))
		spell_buttons[key].disabled = not actions.known(self,key) or (mode != "prep" and (mode != "battle" or paused or not equipped or left > 0.000001))
	add_test.disabled = mode != "prep" or not sandbox
	test_stage_picker.disabled = mode != "prep" or not sandbox
	test_prestige_picker.editable = mode == "prep" and sandbox
	test_protected_toggle.disabled = mode != "prep" or not sandbox
	native_ui.refresh()
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,1152,768),Color("#10141c"))
	if balance.is_empty():
		return
	native_art.draw_background(self)
	draw_line(FIELD.get_center(),FIELD.get_center()+aim*35,Color.WHITE,2)
	for trap in traps:
		draw_circle(_screen(trap.p),float(trap.radius)*SCALE,Color("#cba95b"),false,2.0)
	for zone in hazards:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.7,0.2,0.20))
	for zone in actions.zones:
		var color = Color(actions.SPELLS[zone.key].color)
		color.a = 0.25
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,color)
	for t in totems:
		if t.hp > 0:
			draw_circle(_screen(t.p),9,Color("#51dcc0"))
			_draw_health(_screen(t.p),float(t.hp)/float(t.max_hp),9)
	for egg in design_rules.eggs:
		var p = _screen(egg.p)
		draw_circle(p,10,Color("#dfad78"))
		draw_circle(p,10,Color("#a45d42"),false,2)
		_draw_health(p,1.0-clampf((float(egg.hatch)-elapsed)/30.0,0,1),10)
	for cloud in design_rules.clouds:
		draw_circle(_screen(cloud.p),1.5*SCALE,Color(.42,.55,.44,.25))
	for h in heroes:
		var c: Dictionary = h.get("capture",{})
		if not c.is_empty():
			draw_circle(_screen(h.p),18,Color("#d49c62"),false,3)
			draw_arc(_screen(h.p),22,-PI/2,-PI/2+TAU*clampf((float(c.expires)-elapsed)/5.0,0,1),24,Color("#f4e3b2"),2)
			draw_string(ThemeDB.fallback_font,_screen(h.p)+Vector2(-20,-25),"%d/%d"%[int(c.progress),int(c.required)],HORIZONTAL_ALIGNMENT_LEFT,-1,12)
		if h.hp > 0:
			if h.base.id == "necromancer" and h.beam_target != -1:
				for e in enemies:
					if e.uid == h.beam_target and e.hp > 0:
						draw_line(_screen(h.p),_screen(e.p),Color("#83d6c3"),3)
			if float(h.sanctuary_until) > elapsed:
				draw_circle(_screen(h.p),float(balance.abilities.nun.sanctuaryRadius)*SCALE,Color(0.6,0.85,0.65,0.2))
			if float(h.shield) > 0 and float(h.shield_until) > elapsed:
				draw_circle(_screen(h.p),15,Color("#9ddaff"),false,2)
			var p = _screen(h.p)
			var tint = Color.WHITE
			if h.summon=="spectral":
				tint = Color(0.65,0.9,1.0,0.5)
			elif h.invisible_until>elapsed:
				tint.a = 0.45
			elif str(h.base.get("skin","")).contains(":epic"):
				tint = Color("#d6b8ff")
			elif str(h.base.get("skin","")).contains(":legendary"):
				tint = Color("#ffe4a0")
			var actor_scale = 1.35 if h.bear_until>elapsed or h.get("werewolf",false) or h.get("demon",false) else (0.7 if h.summon!="" else 1.0)
			var sprite_id = str(h.summon) if h.summon in ["hound","undead","young_dragon"] else str(h.base.id)
			var bob = sin(elapsed*8.0+float(h.uid))*1.0 if mode=="battle" else 0.0
			native_art.draw_actor(self,sprite_id,p+Vector2(0,bob),actor_scale,tint)
			_draw_health(p+Vector2(0,-12*actor_scale),float(h.hp)/float(h.base.hp),12)
	for zone in enemy_zones:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.3,0.15,0.25))
	for pulse in boss_rules.pulses:
		draw_circle(_screen(pulse.p),float(pulse.radius)*SCALE,Color("#e5a5d6"),false,2.0)
	for e in enemies:
		var sig: Dictionary = e.get("signature",{})
		if not sig.is_empty():
			draw_circle(_screen(sig.p),float(sig.radius)*SCALE,Color("#e78b9c"),false,2.0)
		native_art.draw_enemy(self,e,_screen(e.p))
		_draw_health(_screen(e.p)+Vector2(0,-10 if e.boss else -3),float(e.hp)/float(e.max_hp),14)
	for shot in shots:
		draw_line(_screen(shot.p)-Vector2(shot.v).normalized()*12,_screen(shot.p),Color("#edc879"),3)
		draw_circle(_screen(shot.p),3,Color("#fff0b5"))

func _draw_health(p: Vector2, fraction: float, width: float):
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2,4)),Color("#111820"))
	draw_rect(Rect2(p+Vector2(-width,-19),Vector2(width*2*clampf(fraction,0,1),4)),Color("#9be5a0"))

func _show_tree():
	if not is_instance_valid(tree_panel):
		tree_panel = Window.new()
		tree_panel.title = "Skill tree — v1.21 design candidate"
		tree_panel.size = Vector2i(850,620)
		tree_panel.close_requested.connect(tree_panel.hide)
		add_child(tree_panel)
		var layout = VBoxContainer.new()
		layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tree_panel.add_child(layout)
		tree_search = LineEdit.new()
		tree_search.placeholder_text = "Filter by hero, node name or ID"
		tree_search.text_changed.connect(func(_value): _refresh_tree())
		layout.add_child(tree_search)
		var scroll = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		layout.add_child(scroll)
		tree_list = VBoxContainer.new()
		tree_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(tree_list)
	_refresh_tree()
	tree_panel.popup_centered()

func _refresh_tree():
	if not is_instance_valid(tree_list):
		return
	for child in tree_list.get_children():
		tree_list.remove_child(child)
		child.queue_free()
	var query = tree_search.text.to_lower()
	var info = Label.new()
	info.text = "Renown %d   |   Shards %.2f   |   Prestige %d"%[renown,shards,prestige]
	tree_list.add_child(info)
	for tier in range(1,5):
		var btn = _button(tree_list,"Open "+str(merchant.packs[tier].name)+" · "+"Free · "+str(run_kills)+"/"+str(catalog.design.killGoals[tier-1])+" kills · Stage "+str(progression.gateway_stages[tier-1])+" clear",_open_gateway.bind(tier))
		btn.disabled = not progression.can_gateway(self,tier)
	for id in progression.gates:
		var gate: Dictionary = progression.gates[id]
		if not progression.tier_open(self,int(gate.tier)):
			continue
		var line = str(heroes_by_id[gate.hero].name)+" kill challenge: %d / %d"%[int(class_kills.get(gate.hero,0)),gate.goal]
		if query == "" or query in line.to_lower() or query in id.to_lower():
			var lbl = Label.new()
			lbl.text = line+(" · complete (+2 coins)" if progression.has(self,id) else "")
			tree_list.add_child(lbl)
	for id in progression.nodes:
		var n: Dictionary = progression.nodes[id]
		if not progression.tier_open(self,int(n.get("tier",1))) or int(n.get("p",0))>prestige:
			continue
		if query != "" and not query in (str(n.name)+" "+str(n.id)+" "+str(n.effect)).to_lower():
			continue
		var reason = progression.check(self,id)
		var text = "%s · %s %d\n%s\n%s"%[n.name,"Shards" if id.begins_with("R-") else "Renown",progression.cost(self,id),n.effect,reason if reason != "" else "Available"]
		var btn = _button(tree_list,text,_purchase.bind(id))
		btn.disabled = reason != ""
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y = 70
