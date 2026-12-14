extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Presentation only: all transactions use the existing campaign controller.
var g
var root: Control
var overlay: Panel
var body: Control
var right_shop: VBoxContainer
var right_lab: VBoxContainer
var right_battle: VBoxContainer
var right_common: VBoxContainer
var right_meta: VBoxContainer
var collection_selected = ""
var nav: Dictionary = {}
var page = "Home"
var old_mode = ""
var last_key = ""
var title_label: Label
var wave_label: Label
var wave_bar: ProgressBar
var hero_status: Label
var tree_category = 0
var tree_hero = 0
var tree_selected = ""
var map_selected = 1
var reveal: Panel
var reveal_active = false
var theme: Theme
const GOLD = Color("#d7b977")
const INK = Color("#141821")
const MUTED = Color("#aeb6bf")
const COORDS = [Vector2(.12,.40),Vector2(.22,.58),Vector2(.41,.76),Vector2(.62,.60),Vector2(.82,.71),Vector2(.92,.44),Vector2(.90,.19),Vector2(.70,.20),Vector2(.51,.22),Vector2(.31,.18)]
func style(bg: Color,border: Color=Color("#515260"),radius: int=4) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 9
	s.content_margin_right = 9
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s
func make_theme() -> Theme:
	var t = Theme.new()
	t.default_font_size = 16
	t.set_color("font_color","Label",Color("#eee5d3"))
	t.set_color("font_color","Button",Color("#eee5d3"))
	t.set_color("font_disabled_color","Button",Color("#777d87"))
	t.set_stylebox("normal","Button",style(Color("#303542")))
	t.set_stylebox("hover","Button",style(Color("#414653"),GOLD))
	t.set_stylebox("pressed","Button",style(Color("#695638"),GOLD))
	t.set_stylebox("disabled","Button",style(Color("#242833"),Color("#343944")))
	t.set_stylebox("panel","Panel",style(INK,Color("#64616a")))
	t.set_stylebox("panel","PanelContainer",style(Color("#202530")))
	return t
func label(parent: Node,text: String,size: int=16,color: Color=Color("#eee5d3")) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l
func button(parent: Control,text: String,cb: Callable) -> Button:
	var b = g._button(parent,text,cb)
	b.custom_minimum_size.y = 34
	return b
func box(parent: Node,pos: Vector2,size: Vector2) -> VBoxContainer:
	var b = VBoxContainer.new()
	b.position = pos
	b.size = size
	b.add_theme_constant_override("separation",7)
	parent.add_child(b)
	return b
func art(parent: Node,key: String,rect: Rect2,opacity: float=1.0) -> TextureRect:
	var t = TextureRect.new()
	t.position = rect.position
	t.size = rect.size
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.texture = g.native_art.textures.get(key)
	t.modulate.a = opacity
	parent.add_child(t)
	return t
func clear(parent: Node):
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
func build(game):
	g = game
	theme = make_theme()
	root = preload("res://presentation/native_shell.tscn").instantiate()
	root.theme = theme
	g.add_child(root)
	var old_panel = g.merchant_list.get_parent()
	var old_scroll = old_panel.get_parent()
	old_scroll.hide()
	# Retain controller-owned controls and signals; only move presentation.
	var header = root.get_node("Header")
	title_label = label(header,"FANTASY WARRIORS",23,GOLD)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in ["Home","Campaign","Merchant","Skill tree","Collection","Developer"]:
		nav[name] = button(header,name,show_page.bind(name))
	g.status.reparent(root,false)
	g.status.position = Vector2(24,59)
	g.status.size = Vector2(1104,36)
	g.status.add_theme_font_size_override("font_size",18)
	g.message.reparent(root,false)
	g.message.position = Vector2(24,653)
	g.message.size = Vector2(780,92)
	g.message.add_theme_font_size_override("font_size",15)
	# Hide the original unstyled title.
	for child in g.get_children():
		if child is Label and child != g.status and child != g.message:
			child.hide()
	var rail = root.get_node("SidePanel/Scroll/Rail")
	right_common = rail.get_node("Common")
	wave_label = label(right_common,"Preparation",19,GOLD)
	wave_bar = ProgressBar.new()
	wave_bar.custom_minimum_size.y = 14
	wave_bar.show_percentage = false
	right_common.add_child(wave_bar)
	g.start.reparent(right_common,false)
	g.start.add_theme_stylebox_override("normal",style(Color("#655033"),GOLD))
	g.pause_button.reparent(right_common,false)
	button(right_common,"Abandon attempt",g.world._abandon)
	right_shop = rail.get_node("Shop")
	label(right_shop,"MERCHANT",18,GOLD)
	for c in [g.merchant_list,g.reroll_button,g.commission_picker,g.black_preview_button,g.black_preview_label,g.black_pack_picker]:
		c.reparent(right_shop,false)
	for c in g.black_product_buttons:
		c.reparent(right_shop,false)
	right_meta = rail.get_node("Progression")
	label(right_meta,"PROGRESSION",16,GOLD)
	g.prestige_button.reparent(right_meta,false)
	g.endless_button.reparent(right_meta,false)
	g.skin_button.reparent(right_meta,false)
	right_battle = rail.get_node("Battle")
	label(right_battle,"SPELLS",17,GOLD)
	for c in g.spell_buttons.values():
		c.reparent(right_battle,false)
	hero_status = label(right_battle,"",14)
	right_lab = rail.get_node("Developer")
	label(right_lab,"ISOLATED DEVELOPER LAB",16,GOLD)
	for c in [g.test_toggle,g.test_merchant_toggle,g.hero_picker,g.add_test,g.test_stage_picker,g.test_prestige_picker,g.test_protected_toggle]:
		c.reparent(right_lab,false)
	for c in old_panel.get_children():
		if c is CheckButton and c.text.begins_with("Test all spell"):
			c.reparent(right_lab,false)
	button(right_lab,"Enable all registered upgrades",enable_test)
	button(right_lab,"Clear test upgrades",clear_test)
	overlay = root.get_node("PageOverlay")
	body = overlay.get_node("Body")
	show_page("Home")
func enable_test():
	if g.world.sandbox and g.world.mode=="prep":
		g.world.test_spell_nodes = g.world.progression.nodes.keys()
		g.world.tower_hp = g.world._tower_max()
		g._refresh()
func clear_test():
	if g.world.sandbox and g.world.mode=="prep":
		g.world.test_spell_nodes.clear()
		g.world.spell_loadout.clear()
		g.world.tower_hp = g.world._tower_max()
		g._refresh()
func show_page(name: String):
	if g.world.mode=="battle" and name!="Battle":
		return
	page = name
	last_key = ""
	if is_instance_valid(overlay):
		overlay.visible = name!="Battle"
		if overlay.visible:
			rebuild()
		refresh()
func stage_name(i: int) -> String:
	var s: Dictionary = g.world.balance.stages[i-1]
	return str(s.get("name",s.get("title","Stage "+str(i))))
func rebuild():
	clear(body)
	match page:
		"Home": build_home()
		"Campaign": build_map()
		"Merchant": build_merchant()
		"Skill tree": build_tree()
		"Collection": build_collection()
		"Developer": build_lab()
func build_home():
	art(body,"title",Rect2(0,0,780,520),0.66)
	var menu = box(body,Vector2(28,255),Vector2(345,250))
	label(menu,"FANTASY WARRIORS",28,GOLD)
	label(menu,"Native design v1.21 · interim artwork",14)
	button(menu,"Continue campaign",show_page.bind("Campaign"))
	button(menu,"Hero collection",show_page.bind("Collection"))
	button(menu,"Developer lab",show_page.bind("Developer"))
	label(menu,"Prestige %d · Stage %d · %d Renown"%[g.world.prestige,g.world.stage,g.world.renown],15)
func build_map():
	art(body,"map",Rect2(0,0,780,380),0.8)
	var route = Line2D.new()
	route.width = 3
	route.default_color = GOLD
	body.add_child(route)
	for i in range(10):
		var p = Vector2(780,380)*COORDS[i]
		if i<g.world.stage or g.world.campaign_complete:
			route.add_point(p)
		var pin = button(body,str(i+1),select_stage.bind(i+1))
		pin.position = p-Vector2(23,20)
		pin.size = Vector2(46,40)
		pin.disabled = i+1>g.world.stage and not g.world.campaign_complete
		pin.tooltip_text = stage_name(i+1)
		if i+1==g.world.stage:
			pin.add_theme_stylebox_override("normal",style(Color("#695638"),GOLD))
	var info = box(body,Vector2(16,390),Vector2(748,120))
	label(info,"CHAPTER %02d   /   %s"%[map_selected,stage_name(map_selected).to_upper()],20,GOLD)
	label(info,"Current campaign: stage %d · Prestige %d · %d scheduled kills"%( [g.world.stage,g.world.prestige,g.world.run_kills] ),15)
	button(info,"Prepare current stage",show_page.bind("Merchant"))
func select_stage(i: int):
	map_selected = i
	rebuild()
func build_merchant():
	art(body,"merchant",Rect2(0,0,780,520),0.25)
	var info = box(body,Vector2(18,14),Vector2(744,492))
	label(info,"BLACK MARKET" if g.world.black_market.active else "THE MERCHANT",26,GOLD)
	label(info,"%d coins   •   %d queued purchases   •   %d available slots"%[g.world.coins,g.world.queue.size(),g.world.slots_left],17)
	if g.world.black_market.active:
		label(info,"Exclusive opening offers. Use the right-hand panel to buy or return to ordinary stock.",16)
		for p in g.world.black_market.offers:
			label(info,str(p),20,GOLD)
	else:
		var sc = ScrollContainer.new()
		sc.custom_minimum_size.y = 320
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		info.add_child(sc)
		var grid = GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation",10)
		grid.add_theme_constant_override("v_separation",10)
		sc.add_child(grid)
		for i in range(g.world.merchant_rules.stock.offers.size()):
			var o: Dictionary = g.world.merchant_rules.stock.offers[i]
			var card = PanelContainer.new()
			card.custom_minimum_size = Vector2(230,136)
			grid.add_child(card)
			var col = VBoxContainer.new()
			card.add_child(col)
			var pic = TextureRect.new()
			pic.custom_minimum_size = Vector2(0,62)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = g.native_art.sprite(str(o.hero)) if o.type in ["individual","double","triple"] else g.native_art.textures.get("pack")
			col.add_child(pic)
			var b = button(col,g.world.merchant_rules.label(o)+(" • SOLD" if o.sold else " • %dc"%g.world.merchant_rules.price(o)),g.world._buy_offer.bind(i))
			b.disabled = o.sold or g.world.coins<g.world.merchant_rules.price(o) or not g.world._merchant_enabled() or g.world.mode!="prep" or (g.world.campaign_complete and not g.world.sandbox and not g.world._endless_active())
			b.tooltip_text = "Finite offer. Actual hero draws are revealed when the attempt starts."
	label(info,"Purchases reveal their actual heroes at deployment. Unspent coins do not carry into battle.",14,MUTED)
func tree_change(i: int):
	tree_category = i
	tree_selected = ""
	rebuild()
func hero_change(i: int):
	tree_hero = i
	tree_selected = ""
	rebuild()
func select_node(id: String):
	tree_selected = id
	rebuild()
func build_tree():
	var top = HBoxContainer.new()
	top.position = Vector2(12,10)
	top.size = Vector2(750,38)
	body.add_child(top)
	var select = OptionButton.new()
	for n in ["Campaign trunk","Hero branches","Tower / spells","Legacy"]:
		select.add_item(n)
	select.select(tree_category)
	select.item_selected.connect(tree_change)
	top.add_child(select)
	if tree_category==1:
		var heroes = OptionButton.new()
		for h in g.world.balance.heroes:
			heroes.add_item(str(h.name))
		heroes.select(tree_hero)
		heroes.item_selected.connect(hero_change)
		top.add_child(heroes)
	label(top,"Renown %d   Shards %.2f   P%d"%[g.world.renown,g.world.shards,g.world.prestige],15,GOLD)
	var nodes: Array = []
	for n in g.world.progression.nodes.values():
		var id = str(n.id)
		if (tree_category==0 and id.begins_with("D-T")) or (tree_category==1 and n.get("hero","")==g.world.balance.heroes[tree_hero].id) or (tree_category==2 and (id.begins_with("O-TW") or id.begins_with("O-SP"))) or (tree_category==3 and id.begins_with("R-")):
			nodes.append(n)
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(12,54)
	scroll.size = Vector2(756,304)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var canvas = Control.new()
	canvas.custom_minimum_size = Vector2(732,ceil(nodes.size()/4.0)*82+12)
	scroll.add_child(canvas)
	var positions: Dictionary = {}
	for i in range(nodes.size()):
		positions[nodes[i].id] = Vector2(8+(i%4)*181,8+floori(i/4.0)*82)
	for n in nodes:
		var edges: Array = []
		for group in g.world.progression.compile_requirements(str(n.prerequisites)):
			for id in group:
				if id!=n.id and positions.has(id) and not id in edges:
					edges.append(id)
		for id in edges:
			if positions.has(id):
				var line = Line2D.new()
				line.width = 2
				line.default_color = GOLD if g.world._owns(id) else Color("#4c5361")
				line.add_point(positions[id]+Vector2(83,32))
				line.add_point(positions[n.id]+Vector2(83,32))
				canvas.add_child(line)
	for n in nodes:
		var reason = g.world.progression.check(g.world,n.id)
		var b = button(canvas,str(n.name)+"\n"+str(n.cost)+(" S" if str(n.id).begins_with("R-") else " R"),select_node.bind(n.id))
		b.position = positions[n.id]
		b.size = Vector2(166,65)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size",13)
		b.tooltip_text = reason if reason!="" else str(n.effect)
		if g.world._owns(n.id):
			b.add_theme_stylebox_override("normal",style(Color("#304f42"),Color("#82b697")))
		elif reason=="":
			b.add_theme_stylebox_override("normal",style(Color("#51442d"),GOLD))
		if n.id==tree_selected:
			b.add_theme_stylebox_override("normal",style(Color("#655638"),GOLD))
	var detail = box(body,Vector2(14,367),Vector2(748,143))
	if tree_selected!="" and g.world.progression.nodes.has(tree_selected):
		var n: Dictionary = g.world.progression.nodes[tree_selected]
		var reason = g.world.progression.check(g.world,tree_selected)
		label(detail,str(n.name),19,GOLD)
		var desc = label(detail,str(n.effect),15)
		desc.custom_minimum_size.y = 38
		var b = button(detail,"Purchase · "+str(n.cost)+(" Shards" if tree_selected.begins_with("R-") else " Renown") if reason=="" else reason,g.world._purchase.bind(tree_selected))
		b.disabled = reason!=""
	elif tree_category==0:
		label(detail,"Pack gateways · clear the stage and complete the kill milestone",16,GOLD)
		var row = HBoxContainer.new()
		detail.add_child(row)
		for tier in range(1,5):
			var b = button(row,str(g.world.merchant.packs[tier].name),g.world._open_gateway.bind(tier))
			b.disabled = not g.world.progression.can_gateway(g.world,tier)
			b.tooltip_text = "%d / %d scheduled kills; stage %d required"%[g.world.run_kills,g.world.catalog.design.killGoals[tier-1],g.world.catalog.design.stageGoals[tier-1]]
	elif tree_category==1:
		var id = g.world.balance.heroes[tree_hero].id
		var goal = int(g.world.catalog.skills.gateGoals.get(id,0))
		label(detail,"Class challenge · %d / %d kills"%[g.world.class_kills.get(id,0),goal],18,GOLD)
		label(detail,"Select any tile to inspect its effect and prerequisites. Green = owned; gold = available.",15)
	else:
		label(detail,"Select a tile to inspect the upgrade.",16,MUTED)
func build_collection():
	var top = box(body,Vector2(14,10),Vector2(750,500))
	if collection_selected!="" and collection_selected in g.world.discovered_heroes:
		var h = g.world.heroes_by_id[collection_selected]
		button(top,"Back to collection",select_collection.bind(""))
		label(top,str(h.name),24,GOLD)
		var portrait = TextureRect.new()
		portrait.custom_minimum_size.y = 150
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.texture = g.native_art.portrait(h.id)
		top.add_child(portrait)
		label(top,"Base HP %s · Damage %s · Attack rate %s"%[h.hp,h.damage,h.speed],17)
		label(top,"Skins · battlefield rolls use unlocked variants only",17,GOLD)
		var rows = HBoxContainer.new()
		top.add_child(rows)
		for variant in g.world.campaign.VARIANTS:
			var owned = variant.key=="default" or (str(h.id)+":"+str(variant.key)) in g.world.owned_skins
			var col = VBoxContainer.new()
			col.custom_minimum_size.x = 135
			rows.add_child(col)
			label(col,str(variant.key).capitalize(),15,GOLD if owned else MUTED)
			label(col,("Unlocked · x%.1f"%float(variant.multiplier)) if owned else "Locked",13)
		return
	label(top,"HERO COLLECTION  ·  %d / 15 discovered"%g.world.discovered_heroes.size(),21,GOLD)
	label(top,"%d skins unlocked · duplicate protection %d / 3"%[g.world.owned_skins.size(),g.world.skin_streak],15)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 420
	top.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",5)
	grid.add_theme_constant_override("v_separation",7)
	scroll.add_child(grid)
	for h in g.world.balance.heroes:
		var known = h.id in g.world.discovered_heroes
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(142,140)
		grid.add_child(card)
		var col = VBoxContainer.new()
		card.add_child(col)
		var pic = TextureRect.new()
		pic.custom_minimum_size = Vector2(0,76)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = g.native_art.portrait(h.id)
		pic.modulate = Color.WHITE if known else Color("#242631")
		col.add_child(pic)
		label(col,str(h.name) if known else "Undiscovered",15,GOLD if known else MUTED)
		var owned = g.world.owned_skins.filter(func(s): return str(s).begins_with(str(h.id)+":"))
		label(col,("Base + "+str(owned.size())+" skins") if known else "Open its pack",12,MUTED)
		if known:
			card.tooltip_text = "HP %s · Damage %s · %s"%[h.hp,h.damage,", ".join(PackedStringArray(owned))]
			button(col,"View",select_collection.bind(h.id))
func select_collection(id: String):
	collection_selected = id
	rebuild()
func build_lab():
	art(body,"title",Rect2(0,0,780,520),0.22)
	var info = box(body,Vector2(24,24),Vector2(728,450))
	label(info,"DEVELOPER LAB",28,GOLD)
	label(info,"Isolated sandbox. Select stage, prestige and heroes from the right rail, then start a test battle. Campaign Renown, Shards and discovery are not changed.",18)
	label(info,"Queued heroes: "+str(g.world.queue),17)
	label(info,"Test upgrades: "+str(g.world.test_spell_nodes.size()),17)
	button(info,"Return to campaign",show_page.bind("Campaign"))
func open_reveal():
	if g.world.verification_mode or g.world.sandbox or g.world.heroes.is_empty():
		return
	g.world.paused = true
	reveal_active = true
	reveal = Panel.new()
	reveal.position = g.FIELD.position
	reveal.size = g.FIELD.size
	root.add_child(reveal)
	art(reveal,"merchant",Rect2(0,0,780,520),0.25)
	var col = box(reveal,Vector2(20,18),Vector2(740,484))
	label(col,"YOUR WARRIORS",25,GOLD)
	var sc = ScrollContainer.new()
	sc.custom_minimum_size.y = 365
	col.add_child(sc)
	var grid = GridContainer.new()
	grid.columns = 5
	sc.add_child(grid)
	for h in g.world.heroes:
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(140,126)
		grid.add_child(card)
		var v = VBoxContainer.new()
		card.add_child(v)
		var pic = TextureRect.new()
		pic.custom_minimum_size.y = 72
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = g.native_art.portrait(h.base.id)
		v.add_child(pic)
		label(v,str(h.base.name),15,GOLD)
		label(v,str(h.base.get("skin","default")).get_slice(":",1).capitalize(),12,MUTED)
	button(col,"Begin battle",close_reveal)
	reveal.modulate.a = 0
	var tween = g.create_tween()
	tween.tween_property(reveal,"modulate:a",1.0,0.25)
func close_reveal():
	if is_instance_valid(reveal):
		reveal.queue_free()
	reveal_active = false
	if g.world.mode=="battle":
		g.world.paused = false
	g._refresh()
func refresh():
	if not is_instance_valid(overlay):
		return
	if g.world.mode=="battle" and old_mode!="battle":
		page = "Battle"
		overlay.hide()
		open_reveal()
	elif g.world.mode!="battle" and old_mode=="battle":
		if reveal_active:
			if is_instance_valid(reveal):
				reveal.queue_free()
			reveal_active = false
		page = "Merchant"
		overlay.show()
		last_key = ""
	old_mode = g.world.mode
	for name in nav:
		nav[name].disabled = g.world.mode=="battle"
		nav[name].modulate = GOLD if name==page else Color.WHITE
	right_shop.visible = page=="Merchant" and g.world.mode=="prep"
	right_meta.visible = page in ["Campaign","Merchant","Collection"] and g.world.mode=="prep"
	g.start.visible = g.world.mode!="prep" or page in ["Merchant","Developer"]
	right_lab.visible = page=="Developer" and g.world.mode=="prep"
	right_battle.visible = g.world.mode=="battle" or page=="Merchant"
	g.pause_button.visible = g.world.mode=="battle"
	g.pause_button.disabled = reveal_active or g.world.mode!="battle"
	wave_label.text = ("PAUSED" if g.world.paused else ("BATTLE" if g.world.mode=="battle" else g.world.mode.to_upper()))+"  ·  "+stage_name(g.world.stage)
	wave_bar.max_value = maxf(1.0,float(g.world._wave_slots()))
	wave_bar.value = g.world.scheduled_kills
	if g.world.mode=="battle":
		refresh_battle_hud()
	else:
		hero_status.text = "Equip available spells before battle."
		var key = str([page,g.world.stage,g.world.mode,g.world.coins,g.world.owned,g.world.legacy_owned,g.world.discovered_heroes,g.world.owned_skins,g.world.renown,g.world.shards,g.world.queue,g.world.merchant_rules.stock.get("offers",[]),g.world.black_market.active,g.world.run_kills,g.world.class_kills,g.world.prestige,g.world.test_spell_nodes.size()])
		if key!=last_key:
			last_key = key
			if overlay.visible:
				rebuild()

func refresh_battle_hud():
	if not is_instance_valid(overlay) or g.world.mode!="battle":
		return
	wave_label.text = ("PAUSED" if g.world.paused else "BATTLE")+"  ·  "+stage_name(g.world.stage)
	wave_bar.max_value = maxf(1.0,float(g.world._wave_slots()))
	wave_bar.value = g.world.scheduled_kills
	var alive = g.world.heroes.filter(func(h): return h.hp>0 and h.summon=="").size()
	var captured = g.world.heroes.filter(func(h): return not ActorFields.read_field(h,"capture",{}).is_empty()).size()
	hero_status.text = "Tower: %d / %d HP\nLiving warriors: %d\nCaptured: %d\nDefeated: %d / %d\nRenown earned: %d\nTime: %02d:%02d"%[ceil(g.world.tower_hp),ceil(g.world._tower_max()),alive,captured,g.world.scheduled_kills,g.world._wave_slots(),g.world.earned,int(g.world.elapsed/60),int(g.world.elapsed)%60]
	for e in g.world.enemies:
		if e.boss and e.hp>0:
			hero_status.text += "\nBOSS · %d / %d HP"%[ceil(e.hp),ceil(e.max_hp)]
	for h in g.world.heroes:
		if h.summon=="" and (h.hp>0 or not ActorFields.read_field(h,"capture",{}).is_empty()):
			hero_status.text += "\n"+str(h.base.name)+" · "+("%d HP"%ceil(h.hp) if h.hp>0 else "CAPTURED")
