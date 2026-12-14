extends "res://presentation/world_bridge.gd"
const ActorFields = preload("res://core/entities/actor_state.gd")
# Godot scene and input adapter. Gameplay lives in res://core/.
var native_art = preload("res://scripts/native_art.gd").new()
var native_ui = preload("res://scripts/native_ui.gd").new()
var prestige_button: Button
var endless_button: Button
var skin_button: Button
var prestige_confirm: ConfirmationDialog
var commission_picker: OptionButton
var tree_list: VBoxContainer
var tree_search: LineEdit
var merchant_list: VBoxContainer
var reroll_button: Button
var offer_buttons: Array = []
var reserve_buttons: Array = []
var test_merchant_toggle: CheckButton
var black_preview_button: Button
var black_preview_label: Label
var black_product_buttons: Array = []
var black_pack_picker: OptionButton
var upgrade_buttons: Dictionary = {}
var spell_buttons: Dictionary = {}
var test_stage_picker: OptionButton
var test_prestige_picker: SpinBox
var test_protected_toggle: CheckButton
var status: Label
var message: Label
var buy: Button
var start: Button
var pause_button: Button
var test_toggle: CheckButton
var hero_picker: OptionButton
var add_test: Button
var tree_panel: Window
const NATIVE_UPGRADES = ["D-T1-1","D-T1-2","D-T1-3","D-T1-4","O-TW01","O-TW02"]

func _ready():
	if not world.initialize_catalogue():
		return
	native_art.load_art()
	_build_ui()
	native_ui.build(self)
	world.changed.connect(_refresh)
	world.stock_changed.connect(_rebuild_shop)
	world.tree_changed.connect(_refresh_tree)
	world.frame_changed.connect(queue_redraw)
	world.hud_changed.connect(_refresh_combat_hud)
	world.initialize_session()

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

func _ask_prestige():
	if _can_edit_progress() and run_highest > 0:
		prestige_confirm.dialog_text = "Prestige for %d Shards? Ordinary upgrades, gates, Renown and class kills reset. Legacy and skins persist."%_prestige_payout()
		prestige_confirm.popup_centered()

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
		var c: Dictionary = ActorFields.read_field(h,"capture",{})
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
			var actor_scale = 1.35 if h.bear_until>elapsed or ActorFields.read_field(h,"werewolf",false) or ActorFields.read_field(h,"demon",false) else (0.7 if h.summon!="" else 1.0)
			var sprite_id = str(h.summon) if h.summon in ["hound","undead","young_dragon"] else str(h.base.id)
			var bob = sin(elapsed*8.0+float(h.uid))*1.0 if mode=="battle" else 0.0
			native_art.draw_actor(self,sprite_id,p+Vector2(0,bob),actor_scale,tint)
			_draw_health(p+Vector2(0,-12*actor_scale),float(h.hp)/float(h.base.hp),12)
	for zone in enemy_zones:
		draw_circle(_screen(zone.p),float(zone.radius)*SCALE,Color(0.85,0.3,0.15,0.25))
	for pulse in boss_rules.pulses:
		draw_circle(_screen(pulse.p),float(pulse.radius)*SCALE,Color("#e5a5d6"),false,2.0)
	for e in enemies:
		var sig: Dictionary = ActorFields.read_field(e,"signature",{})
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

func _black_buy(index: int):
	world._black_buy(index,black_pack_picker.selected)

func _commission_changed(index: int):
	world._commission_changed(str(commission_picker.get_item_metadata(index)))

func _queue_test():
	if hero_picker.selected>=0 and hero_picker.selected<balance.heroes.size():
		world._queue_test(balance.heroes[hero_picker.selected].id)

func _toggle_test(on: bool):
	if mode!="prep" or sandbox==on:
		return
	if on:
		test_stage_picker.select(stage-1)
	world._toggle_test(on)
	if not on:
		test_merchant_toggle.set_pressed_no_signal(false)
