extends Node2D
var world = preload("res://core/battle_world.gd").new()
const FIELD = Rect2(24,108,780,520)
const SCALE = 26.0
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
	$Battlefield.configure(world,native_art)
	_build_ui()
	native_ui.build(self)
	world.changed.connect(_refresh)
	world.stock_changed.connect(_rebuild_shop)
	world.tree_changed.connect(_refresh_tree)
	world.frame_changed.connect($Battlefield.queue_redraw)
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
	reroll_button = _button(panel,"Reroll stock",world._reroll_shop)
	commission_picker = OptionButton.new()
	commission_picker.item_selected.connect(_commission_changed)
	panel.add_child(commission_picker)
	test_merchant_toggle = CheckButton.new()
	test_merchant_toggle.text = "Test all merchant products"
	test_merchant_toggle.toggled.connect(world._toggle_merchant_test)
	panel.add_child(test_merchant_toggle)
	black_preview_button = _button(panel,"Preview Black Market",world._black_preview_pressed)
	black_preview_label = Label.new()
	black_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	black_preview_label.custom_minimum_size.x = 280
	panel.add_child(black_preview_label)
	black_pack_picker = OptionButton.new()
	for pack in world.merchant.packs:
		black_pack_picker.add_item(str(pack.name))
	black_pack_picker.item_selected.connect(func(_value): _refresh())
	panel.add_child(black_pack_picker)
	for i in range(3):
		black_product_buttons.append(_button(panel,"",_black_buy.bind(i)))
	start = _button(panel, "Start attempt", world._start_or_continue)
	pause_button = _button(panel, "Pause", world._toggle_pause)
	_button(panel, "Abandon attempt", world._abandon)
	_button(panel, "Skill tree / pack gates", _show_tree)
	prestige_button = _button(panel,"Prestige",_ask_prestige)
	endless_button = _button(panel,"Enter Endless",world._toggle_endless)
	skin_button = _button(panel,"Open skin box (1 Shard)",world._open_skin_box)
	prestige_confirm = ConfirmationDialog.new()
	prestige_confirm.confirmed.connect(world._prestige_now)
	add_child(prestige_confirm)
	for id in NATIVE_UPGRADES:
		var node = world._skill_node(id)
		var btn = _button(panel, str(node.name)+" ("+str(world._cost(node))+" Renown)", world._purchase.bind(id))
		btn.custom_minimum_size.y = 25
		upgrade_buttons[id] = btn
	test_toggle = CheckButton.new()
	test_toggle.text = "Isolated developer test"
	test_toggle.toggled.connect(_toggle_test)
	panel.add_child(test_toggle)
	hero_picker = OptionButton.new()
	for h in world.balance.heroes:
		hero_picker.add_item(h.name)
	panel.add_child(hero_picker)
	add_test = _button(panel, "Queue selected test hero", _queue_test)
	test_stage_picker = OptionButton.new()
	for i in range(10):
		test_stage_picker.add_item("Test stage "+str(i+1))
	test_stage_picker.item_selected.connect(world._test_stage_changed)
	panel.add_child(test_stage_picker)
	test_prestige_picker = SpinBox.new()
	test_prestige_picker.max_value = 10
	test_prestige_picker.step = 1
	test_prestige_picker.prefix = "Test prestige: "
	test_prestige_picker.value_changed.connect(func(value): world.test_prestige = int(value))
	panel.add_child(test_prestige_picker)
	test_protected_toggle = CheckButton.new()
	test_protected_toggle.text = "Protected first attempt"
	test_protected_toggle.toggled.connect(func(value): world.test_protected = value)
	panel.add_child(test_protected_toggle)
	var test_magic = CheckButton.new()
	test_magic.text = "Test all spell / tower upgrades"
	test_magic.toggled.connect(world._toggle_test_magic)
	panel.add_child(test_magic)
	for key in world.actions.SPELLS:
		var button = _button(panel,str(key).capitalize(),world._spell_pressed.bind(key))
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
	if world._can_edit_progress() and world.run_highest > 0:
		prestige_confirm.dialog_text = "Prestige for %d Shards? Ordinary upgrades, gates, Renown and class kills reset. Legacy and skins persist."%world._prestige_payout()
		prestige_confirm.popup_centered()

func _rebuild_shop():
	for child in merchant_list.get_children():
		merchant_list.remove_child(child)
		child.queue_free()
	offer_buttons.clear()
	reserve_buttons.clear()
	for i in range(world.merchant_rules.stock.offers.size()):
		var line = HBoxContainer.new()
		merchant_list.add_child(line)
		var btn = _button(line,"",world._buy_offer.bind(i))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		offer_buttons.append(btn)
		var reserve = _button(line,"Hold",world._reserve_offer.bind(i))
		reserve_buttons.append(reserve)
	buy = offer_buttons[0]
	world.slots_left = world.merchant_rules.stock.offers.filter(func(o): return not o.sold).size()

func _unhandled_input(event):
	if world.mode != "battle" or world.paused:
		return
	var p = Vector2.ZERO
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
		p = event.position
	else:
		return
	if not FIELD.has_point(p):
		return
	var pressed = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed and not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch",true))
	if pressed and world.actions.pointer(world,(p-FIELD.get_center())/SCALE):
		get_viewport().set_input_as_handled()
		_refresh()
		return
	if world.actions.armed == "" and p.distance_to(FIELD.get_center()) > 1:
		world.aim = (p-FIELD.get_center()).normalized()

func _refresh_combat_hud():
	status.text = "Tower %d / %d HP   |   Renown earned %d   |   %d defeated" % [ceil(world.tower_hp),ceil(world._tower_max()),world.earned,world.kills]
	message.text = ("SAVE FAILED — previous save retained. " if world.save_failed else "")+world.last_message
	for key in spell_buttons:
		var equipped = key in world.actions.loadout(world)
		var left = maxf(0.0,float(world.actions.ready_at.get(key,0.0))-world.elapsed)
		spell_buttons[key].text = str(key).capitalize()+(" [armed]" if world.actions.armed==key else (" %.1fs"%left if left>0 else ""))
		spell_buttons[key].disabled = not world.actions.known(world,key) or world.paused or not equipped or left>0.000001
	native_ui.refresh_battle_hud()

func _refresh():
	if world.simulation_mode:
		return
	status.text = "Stage %02d / 10   |   Coins %d   |   Renown %d   |   Tower %d HP   |   %d defeated" % [world.stage,world.coins,world.renown,ceil(world.tower_hp),world.kills]
	message.text = ("SAVE FAILED — previous save retained. " if world.save_failed else "")+("Campaign cleared. " if world.campaign_complete and not world.sandbox else "")+world.last_message
	prestige_button.text = "Prestige (+%d Shards)"%world._prestige_payout()
	prestige_button.disabled = not world._can_edit_progress() or world.run_highest == 0
	endless_button.text = "Exit Endless · wave %d"%world.endless_wave if world._endless_active() else "Enter Endless · best %d"%world.endless_best
	endless_button.disabled = not world._can_edit_progress() or not world.campaign_complete
	skin_button.text = "Skin box · %.2f Shards · %d owned"%[world.shards,world.owned_skins.size()]
	skin_button.disabled = not world._can_edit_progress() or world.prestige < 3 or world.shards < 1.0 or world.discovered_heroes.is_empty() or world._endless_active()
	if world._endless_active():
		status.text = "Endless wave %d · Coins %d · Renown %d · Tower %d HP"%[world.endless_wave,world.coins,world.renown,ceil(world.tower_hp)]
	for i in range(offer_buttons.size()):
		var o: Dictionary = world.merchant_rules.stock.offers[i]
		var cost = world.merchant_rules.price(o)
		offer_buttons[i].text = world.merchant_rules.label(o)+(" [Sold]" if o.sold else " · "+str(cost)+"c")
		offer_buttons[i].disabled = world.mode != "prep" or not world._merchant_enabled() or (world.campaign_complete and not world.sandbox and not world._endless_active()) or o.sold or world.coins < cost
		reserve_buttons[i].visible = "D-T2-3" in world.merchant_rules.stock.flags
		reserve_buttons[i].text = "Held" if o.reserved else "Hold"
		reserve_buttons[i].disabled = world.mode != "prep" or not world._merchant_enabled() or o.sold or o.anchor != ""
	reroll_button.disabled = world.mode != "prep" or (not world.black_market.active and (not world._merchant_enabled() or not world.merchant_rules.can_reroll(world.coins,world.queue.is_empty())))
	reroll_button.text = "Return to ordinary shop" if world.black_market.active else "Reroll (%d free / %d paid)"%[world.merchant_rules.stock.free,world.merchant_rules.stock.paid]
	commission_picker.visible = world._owns("D-T5-3") and not world.sandbox
	commission_picker.disabled = not world._can_edit_progress()
	if commission_picker.visible:
		commission_picker.clear()
		commission_picker.add_item("No commission")
		commission_picker.set_item_metadata(0,"")
		for id in world.discovered_heroes:
			commission_picker.add_item(str(world.heroes_by_id[id].name))
			var i = commission_picker.item_count-1
			commission_picker.set_item_metadata(i,id)
			if world.commission == id:
				commission_picker.select(i)
	test_merchant_toggle.disabled = world.mode != "prep" or not world.sandbox
	black_preview_button.visible = world.black_market.active or (world.sandbox and world.test_merchant)
	black_preview_button.disabled = world.mode != "prep" or (not world.queue.is_empty() and not world.black_market.active) or world.black_market.returned
	black_preview_button.text = "Return to normal merchant" if world.black_market.active else "Preview Black Market"
	black_preview_label.visible = world.black_market.active or world.black_market.returned
	black_preview_label.text = "BLACK MARKET — provisional pricing\nModifiers: "+", ".join(PackedStringArray(world.black_market.modifiers))+"\nQueued Shards: "+str(world.black_market.preview_shards)
	black_pack_picker.visible = world.black_market.active
	black_pack_picker.disabled = world.mode != "prep"
	for tier in range(black_pack_picker.item_count):
		black_pack_picker.set_item_disabled(tier,not tier in world.merchant_rules.stock.tiers)
	for i in range(black_product_buttons.size()):
		var button: Button = black_product_buttons[i]
		button.visible = world.black_market.active and i < world.black_market.offers.size()
		button.disabled = world.mode != "prep" or not world.black_market.can_buy(world,i,black_pack_picker.selected)
		if i < world.black_market.offers.size():
			button.text = str(world.black_market.offers[i])+(" [Sold]" if i in world.black_market.sold else " · "+str(world.black_market.price(world,i,black_pack_picker.selected))+"c")
	for id in upgrade_buttons:
		var node = world._skill_node(id)
		upgrade_buttons[id].disabled = world.progression.check(world,id) != ""
	start.disabled = world.mode == "battle" or (world.mode == "prep" and (world.queue.is_empty() or (world.campaign_complete and not world.sandbox and not world._endless_active())))
	start.text = "Continue" if world.mode == "won" or world.mode == "lost" else "Start attempt"
	pause_button.disabled = world.mode != "battle"
	pause_button.text = "Resume" if world.paused else "Pause"
	test_toggle.disabled = world.mode != "prep"
	for key in spell_buttons:
		var equipped = key in world.actions.loadout(world)
		var left = maxf(0.0,float(world.actions.ready_at.get(key,0.0))-world.elapsed)
		spell_buttons[key].text = str(key).capitalize()+(" [armed]" if world.actions.armed == key else (" [equipped]" if equipped and world.mode == "prep" else (" %.1fs"%left if left > 0 else "")))
		spell_buttons[key].disabled = not world.actions.known(world,key) or (world.mode != "prep" and (world.mode != "battle" or world.paused or not equipped or left > 0.000001))
	add_test.disabled = world.mode != "prep" or not world.sandbox
	test_stage_picker.disabled = world.mode != "prep" or not world.sandbox
	test_prestige_picker.editable = world.mode == "prep" and world.sandbox
	test_protected_toggle.disabled = world.mode != "prep" or not world.sandbox
	native_ui.refresh()
	$Battlefield.queue_redraw()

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
	info.text = "Renown %d   |   Shards %.2f   |   Prestige %d"%[world.renown,world.shards,world.prestige]
	tree_list.add_child(info)
	for tier in range(1,5):
		var btn = _button(tree_list,"Open "+str(world.merchant.packs[tier].name)+" · "+"Free · "+str(world.run_kills)+"/"+str(world.catalog.design.killGoals[tier-1])+" kills · Stage "+str(world.progression.gateway_stages[tier-1])+" clear",world._open_gateway.bind(tier))
		btn.disabled = not world.progression.can_gateway(world,tier)
	for id in world.progression.gates:
		var gate: Dictionary = world.progression.gates[id]
		if not world.progression.tier_open(world,int(gate.tier)):
			continue
		var line = str(world.heroes_by_id[gate.hero].name)+" kill challenge: %d / %d"%[int(world.class_kills.get(gate.hero,0)),gate.goal]
		if query == "" or query in line.to_lower() or query in id.to_lower():
			var lbl = Label.new()
			lbl.text = line+(" · complete (+2 coins)" if world.progression.has(world,id) else "")
			tree_list.add_child(lbl)
	for id in world.progression.nodes:
		var n: Dictionary = world.progression.nodes[id]
		if not world.progression.tier_open(world,int(n.get("tier",1))) or int(n.get("p",0))>world.prestige:
			continue
		if query != "" and not query in (str(n.name)+" "+str(n.id)+" "+str(n.effect)).to_lower():
			continue
		var reason = world.progression.check(world,id)
		var text = "%s · %s %d\n%s\n%s"%[n.name,"Shards" if id.begins_with("R-") else "Renown",world.progression.cost(world,id),n.effect,reason if reason != "" else "Available"]
		var btn = _button(tree_list,text,world._purchase.bind(id))
		btn.disabled = reason != ""
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y = 70

func _black_buy(index: int):
	world._black_buy(index,black_pack_picker.selected)

func _commission_changed(index: int):
	world._commission_changed(str(commission_picker.get_item_metadata(index)))

func _queue_test():
	if hero_picker.selected>=0 and hero_picker.selected<world.balance.heroes.size():
		world._queue_test(world.balance.heroes[hero_picker.selected].id)

func _toggle_test(on: bool):
	if world.mode!="prep" or world.sandbox==on:
		return
	if on:
		test_stage_picker.select(world.stage-1)
	world._toggle_test(on)
	if not on:
		test_merchant_toggle.set_pressed_no_signal(false)

func _physics_process(delta):
	world._physics_process(delta)
