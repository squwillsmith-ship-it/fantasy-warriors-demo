extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Presentation only: all transactions use the existing campaign controller.
var g
var root: Control
var overlay: Panel
var body: Control
var page_host: Control
var pages: Dictionary = {}
var graph_key = ""
var graph_buttons: Dictionary = {}
var graph_edges: Array = []
const PAGE_SCENES = {
	"Home":preload("res://presentation/pages/home.tscn"),
	"Campaign":preload("res://presentation/pages/campaign.tscn"),
	"Merchant":preload("res://presentation/pages/merchant.tscn"),
	"Skill tree":preload("res://presentation/pages/skill_tree.tscn"),
	"Collection":preload("res://presentation/pages/collection.tscn"),
	"Developer":preload("res://presentation/pages/developer.tscn")
}
const OfferCard = preload("res://presentation/pages/offer_card.tscn")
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
var hero_portrait_list: VBoxContainer
var portrait_rows: Dictionary = {}
var tree_category = 0
var tree_hero = 0
var tree_selected = ""
var map_selected = 1
var reveal: Panel
var reveal_active = false
var known_before: Array = []
var seen_appearances: Dictionary = {}
var deployment_serial: int = 0
var outcome_panel: Panel
var selected_uid: int = -1
var inspection_name: Label
var inspection_details: Label
var inspection_portrait: TextureRect
var inspection_hp: ProgressBar
var inspection_charge: ProgressBar
var tower_meter: ProgressBar
var combat_controls: HBoxContainer
var theme: Theme
var reduced_motion: bool = false
var settings_dialog: AcceptDialog
var page_fade: Tween
var ritual_panel: PanelContainer
const GOLD = Color("#d7b977")
const INK = Color("#141821")
const MUTED = Color("#aeb6bf")
const RARITY_COLORS = {"Common":Color("#a3a6ad"),"Uncommon":Color("#78b88d"),"Rare":Color("#658bcf"),"Epic":Color("#ac72d0"),"Legendary":Color("#e6bc65")}
const COORDS = [Vector2(.12,.40),Vector2(.22,.58),Vector2(.41,.76),Vector2(.62,.60),Vector2(.82,.71),Vector2(.92,.44),Vector2(.90,.19),Vector2(.70,.20),Vector2(.51,.22),Vector2(.31,.18)]
func style(bg: Color,border: Color=Color("#515260"),radius: int=0) -> StyleBoxFlat:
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
func set_icon(b: Button,key: String):
	b.icon = g.native_art.icon(key)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width",24)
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
	load_visual_settings()
	theme = make_theme()
	root = preload("res://presentation/native_shell.tscn").instantiate()
	root.theme = theme
	g.add_child(root)
	g.world.visual_event.connect(_menu_visual_event)
	g._build_ui(root)
	set_icon(g.start,"hero")
	set_icon(g.pause_button,"settings")
	set_icon(g.reroll_button,"reroll")
	set_icon(g.prestige_button,"prestige")
	set_icon(g.skin_button,"box")
	for key in g.spell_buttons:
		g.spell_buttons[key].clip_text = true
		set_icon(g.spell_buttons[key],key)
	var header = root.get_node("Header")
	title_label = label(header,"FABLED COMPANY",23,GOLD)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in ["Home","Campaign","Merchant","Skill tree","Collection","Developer"]:
		nav[name] = button(header,name,show_page.bind(name))
	var rail = root.get_node("SidePanel/Scroll/Rail")
	right_common = rail.get_node("Common")
	combat_controls = HBoxContainer.new()
	combat_controls.position = Vector2(12,678)
	combat_controls.size = Vector2(888,42)
	combat_controls.add_theme_constant_override("separation",8)
	root.add_child(combat_controls)
	for b in [g.speed_button,g.pause_button,g.abandon_button]:
		b.reparent(combat_controls,false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combat_controls.hide()
	wave_label = label(right_common,"Preparation",19,GOLD)
	wave_bar = ProgressBar.new()
	wave_bar.custom_minimum_size.y = 14
	wave_bar.show_percentage = false
	right_common.add_child(wave_bar)
	g.start.add_theme_stylebox_override("normal",style(Color("#655033"),GOLD))
	tower_meter = ProgressBar.new()
	tower_meter.custom_minimum_size.y = 12
	tower_meter.show_percentage = false
	right_common.add_child(tower_meter)
	tower_meter.add_theme_stylebox_override("fill",style(Color("#75965b"),Color("#75965b")))
	right_shop = rail.get_node("Shop")
	label(right_shop,"MERCHANT",18,GOLD)
	right_meta = rail.get_node("Progression")
	label(right_meta,"PROGRESSION",16,GOLD)
	right_battle = rail.get_node("Battle")
	label(right_battle,"SPELLS",17,GOLD)
	hero_status = label(right_battle,"",14)
	inspection_name = label(right_battle,"Hero inspection",19,GOLD)
	inspection_portrait = TextureRect.new()
	inspection_portrait.custom_minimum_size.y = 184
	inspection_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	inspection_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_battle.add_child(inspection_portrait)
	inspection_details = label(right_battle,"",14)
	inspection_hp = ProgressBar.new()
	inspection_hp.max_value = 1.0
	inspection_hp.show_percentage = false
	inspection_hp.custom_minimum_size.y = 10
	right_battle.add_child(inspection_hp)
	inspection_charge = ProgressBar.new()
	inspection_charge.max_value = 1.0
	inspection_charge.show_percentage = false
	inspection_charge.custom_minimum_size.y = 7
	inspection_charge.add_theme_stylebox_override("fill",style(Color("#e8b867"),Color("#e8b867")))
	right_battle.add_child(inspection_charge)
	hero_portrait_list = VBoxContainer.new()
	hero_portrait_list.add_theme_constant_override("separation",3)
	right_battle.add_child(hero_portrait_list)
	right_lab = rail.get_node("Developer")
	label(right_lab,"ISOLATED DEVELOPER LAB",16,GOLD)
	button(right_lab,"Enable all registered upgrades",enable_test)
	button(right_lab,"Clear test upgrades",clear_test)
	overlay = root.get_node("PageOverlay")
	page_host = overlay.get_node("Body")
	for name in PAGE_SCENES:
		var view = PAGE_SCENES[name].instantiate()
		page_host.add_child(view)
		view.hide()
		pages[name] = view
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
	if g.world.mode!="prep" and name!="Battle":
		return
	var previous = page
	page = name
	if page=="Campaign":
		map_selected = g.world.stage
	last_key = ""
	if is_instance_valid(overlay):
		overlay.visible = name!="Battle"
		refresh()
		if previous!=name and overlay.visible and not reduced_motion and not g.world.verification_mode:
			if page_fade != null and page_fade.is_valid():
				page_fade.kill()
			page_host.modulate.a = 0.0
			page_fade = page_host.create_tween()
			page_fade.tween_property(page_host,"modulate:a",1.0,0.15)
		else:
			page_host.modulate.a = 1.0
func stage_name(i: int) -> String:
	var s: Dictionary = g.world.balance.stages[i-1]
	return str(s.get("name",s.get("title","Stage "+str(i))))
func rebuild():
	if not pages.has(page):
		return
	for name in pages:
		pages[name].visible = name==page
	body = pages[page]
	match page:
		"Home": build_home()
		"Campaign": build_map()
		"Merchant": build_merchant()
		"Skill tree": build_tree()
		"Collection": build_collection()
		"Developer": build_lab()
func build_home():
	body.get_node("Background").texture = g.native_art.menu_texture("title")
	var menu = body.get_node("Menu")
	clear(menu)
	label(menu,"FABLED COMPANY",28,GOLD)
	label(menu,"A kingdom under siege",14)
	button(menu,"Continue campaign",show_page.bind("Campaign"))
	button(menu,"Hero collection",show_page.bind("Collection"))
	button(menu,"Settings",show_settings)
	button(menu,"Developer lab",show_page.bind("Developer"))
	label(menu,"Prestige %d · Stage %d · %d Renown"%[g.world.prestige,g.world.stage,g.world.renown],15)
func build_map():
	body.get_node("Background").texture = g.native_art.menu_texture("map")
	var route = body.get_node("Route")
	route.clear_points()
	var pins = body.get_node("Pins")
	clear(pins)
	for i in range(10):
		var p = Vector2(780,380)*COORDS[i]
		if i<g.world.stage or g.world.campaign_complete:
			route.add_point(p)
		if i+1>g.world.stage and not g.world.campaign_complete:
			continue
		var pin = button(pins,str(i+1),select_stage.bind(i+1))
		pin.position = p-Vector2(23,20)
		pin.size = Vector2(46,40)
		pin.disabled = i+1>g.world.stage and not g.world.campaign_complete
		pin.tooltip_text = stage_name(i+1)
		pin.icon = g.native_art.stage_icon(i+1)
		pin.expand_icon = true
		pin.add_theme_constant_override("icon_max_width",18)
		if i+1==g.world.stage:
			pin.add_theme_stylebox_override("normal",style(Color("#695638"),GOLD))
	var info = body.get_node("Info")
	clear(info)
	label(info,"CHAPTER %02d   /   %s"%[map_selected,stage_name(map_selected).to_upper()],20,GOLD)
	label(info,"Current campaign: stage %d · Prestige %d · %d scheduled kills"%( [g.world.stage,g.world.prestige,g.world.run_kills] ),15)
	button(info,"Prepare current stage",show_page.bind("Merchant"))
func select_stage(i: int):
	map_selected = i
	if i==g.world.stage:
		show_page("Merchant")
	else:
		rebuild()
func build_merchant():
	body.get_node("Background").texture = g.native_art.menu_texture("merchant")
	var info = body.get_node("Info")
	var active = g.world.black_market.active
	var heading = info.get_node("Heading")
	heading.text = "BLACK MARKET" if active else "THE MERCHANT"
	heading.add_theme_color_override("font_color",GOLD)
	info.get_node("Wallet").text = "%d coins   •   %d queued purchases   •   %d available slots"%[g.world.coins,g.world.queue.size(),g.world.slots_left]
	var black = info.get_node("BlackStock")
	var scroll = info.get_node("StockScroll")
	var grid = scroll.get_node("Grid")
	black.visible = active
	scroll.visible = not active
	clear(black)
	if active:
		label(black,"Exclusive opening offers. Use the right-hand panel to buy or return to ordinary stock.",16)
		for p in g.world.black_market.offers:
			var row = HBoxContainer.new()
			black.add_child(row)
			var pic = TextureRect.new()
			pic.custom_minimum_size = Vector2(32,32)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = g.native_art.black_art(str(p))
			row.add_child(pic)
			label(row,str(p),20,GOLD)
	else:
		var old_scroll = scroll.scroll_vertical
		var stock = g.world.merchant_rules.stock.get("offers",[])
		# Reuse cards whenever the slot count stays constant.
		while grid.get_child_count()>stock.size():
			var child = grid.get_child(grid.get_child_count()-1)
			grid.remove_child(child)
			child.queue_free()
		while grid.get_child_count()<stock.size():
			var i = grid.get_child_count()
			var card = OfferCard.instantiate()
			grid.add_child(card)
			card.get_node("Content/Purchase").pressed.connect(g.world._buy_offer.bind(i))
		for i in range(stock.size()):
			var o: Dictionary = stock[i]
			var card = grid.get_child(i)
			var pic = card.get_node("Content/Artwork")
			pic.texture = g.native_art.offer_art(o)
			var buy_button = card.get_node("Content/Purchase")
			buy_button.text = g.world.merchant_rules.label(o)+(" • SOLD" if o.sold else " • %dc"%g.world.merchant_rules.price(o))
			buy_button.disabled = o.sold or g.world.coins<g.world.merchant_rules.price(o) or not g.world._merchant_enabled() or g.world.mode!="prep" or (g.world.campaign_complete and not g.world.sandbox and not g.world._endless_active())
			buy_button.tooltip_text = "Finite offer. Actual hero draws are revealed when the attempt starts."
		scroll.set_deferred("scroll_vertical",old_scroll)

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
	var top = body.get_node("Top")
	var select = top.get_node("Category")
	var heroes = top.get_node("Hero")
	if select.item_count==0:
		for n in ["Campaign trunk","Hero branches","Tower / spells","Legacy"]:
			select.add_item(n)
		select.item_selected.connect(tree_change)
	if heroes.item_count==0:
		for h in g.world.balance.heroes:
			heroes.add_item(str(h.name))
		heroes.item_selected.connect(hero_change)
	select.select(tree_category)
	heroes.select(tree_hero)
	heroes.visible = tree_category==1
	top.get_node("Currency").text = "Renown %d   Shards %.2f   P%d"%[g.world.renown,g.world.shards,g.world.prestige]
	var scroll = body.get_node("Scroll")
	var canvas = scroll.get_node("Graph")
	var key = str([tree_category,tree_hero if tree_category==1 else 0])
	if key!=graph_key:
		graph_key = key
		clear(canvas)
		graph_buttons.clear()
		graph_edges.clear()
		var nodes: Array = []
		for n in g.world.progression.nodes.values():
			var id = str(n.id)
			if (tree_category==0 and id.begins_with("D-T")) or (tree_category==1 and n.get("hero","")==g.world.balance.heroes[tree_hero].id) or (tree_category==2 and (id.begins_with("O-TW") or id.begins_with("O-SP"))) or (tree_category==3 and id.begins_with("R-")):
				nodes.append(n)
		canvas.custom_minimum_size = Vector2(732,ceil(nodes.size()/4.0)*82+12)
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
					graph_edges.append({"line":line,"source":id})
		for node in nodes:
			var tile = button(canvas,str(node.name)+"\n"+str(node.cost)+(" S" if str(node.id).begins_with("R-") else " R"),select_node.bind(node.id))
			tile.position = positions[node.id]
			tile.size = Vector2(166,65)
			tile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tile.add_theme_font_size_override("font_size",13)
			tile.icon = g.native_art.upgrade_art(str(node.id))
			tile.expand_icon = true
			tile.add_theme_constant_override("icon_max_width",28)
			graph_buttons[node.id] = tile
		scroll.scroll_vertical = 0
	for edge in graph_edges:
		edge.line.default_color = GOLD if g.world._owns(edge.source) else Color("#4c5361")
	for id in graph_buttons:
		var tile = graph_buttons[id]
		var node = g.world.progression.nodes[id]
		var reason = g.world.progression.check(g.world,id)
		tile.tooltip_text = reason if reason!="" else str(node.effect)
		tile.remove_theme_stylebox_override("normal")
		if g.world._owns(id):
			tile.add_theme_stylebox_override("normal",style(Color("#304f42"),Color("#82b697")))
		elif reason=="":
			tile.add_theme_stylebox_override("normal",style(Color("#51442d"),GOLD))
		if id==tree_selected:
			tile.add_theme_stylebox_override("normal",style(Color("#655638"),GOLD))
	var detail = body.get_node("Detail")
	clear(detail)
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
	var list = body.get_node("List")
	var top = body.get_node("Detail")
	var in_detail = collection_selected!="" and collection_selected in g.world.discovered_heroes
	list.visible = not in_detail
	top.visible = in_detail
	clear(top)
	if in_detail:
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
			var preview = TextureRect.new()
			preview.custom_minimum_size = Vector2(72,58)
			preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			preview.texture = g.native_art.sprite(h.id,0,g.native_art.skin_rank(str(variant.key)))
			preview.modulate = Color.WHITE if owned else Color("#242631")
			col.add_child(preview)
			label(col,str(variant.key).capitalize(),15,GOLD if owned else MUTED)
			label(col,("Unlocked · x%.1f"%float(variant.multiplier)) if owned else "Locked",13)
		return
	list.get_node("Heading").text = "HERO COLLECTION  ·  %d / 15 discovered"%g.world.discovered_heroes.size()
	list.get_node("Heading").add_theme_color_override("font_color",GOLD)
	list.get_node("Count").text = "%d skins unlocked · duplicate protection %d / 3"%[g.world.owned_skins.size(),g.world.skin_streak]
	var scroll = list.get_node("Scroll")
	var grid = scroll.get_node("Grid")
	var old_scroll = scroll.scroll_vertical
	clear(grid)
	for h in g.world.balance.heroes:
		var known = h.id in g.world.discovered_heroes
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(142,140)
		grid.add_child(card)
		card.add_theme_stylebox_override("panel",style(Color("#202530"),RARITY_COLORS.get(str(h.rarity),GOLD) if known else Color("#41414b")))
		var col = VBoxContainer.new()
		card.add_child(col)
		var pic = TextureRect.new()
		pic.custom_minimum_size = Vector2(0,76)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = g.native_art.sprite(h.id)
		pic.modulate = Color.WHITE if known else Color("#161820")
		col.add_child(pic)
		label(col,str(h.name) if known else "Undiscovered",15,GOLD if known else MUTED)
		var owned = g.world.owned_skins.filter(func(s): return str(s).begins_with(str(h.id)+":"))
		label(col,str(h.rarity) if known else "Open its pack",12,RARITY_COLORS.get(str(h.rarity),MUTED) if known else MUTED)
		if known:
			card.tooltip_text = "HP %s · Damage %s · %s"%[h.hp,h.damage,", ".join(PackedStringArray(owned))]
			button(col,"View",select_collection.bind(h.id))
	scroll.set_deferred("scroll_vertical",old_scroll)
func select_collection(id: String):
	collection_selected = id
	rebuild()
func build_lab():
	body.get_node("Background").texture = g.native_art.menu_texture("title")
	var info = body.get_node("Info")
	clear(info)
	label(info,"DEVELOPER LAB",28,GOLD)
	label(info,"Isolated sandbox. Select stage, prestige and heroes from the right rail, then start a test battle. Campaign Renown, Shards and discovery are not changed.",18)
	label(info,"Queued heroes: "+str(g.world.queue),17)
	label(info,"Test upgrades: "+str(g.world.test_spell_nodes.size()),17)
	button(info,"Return to campaign",show_page.bind("Campaign"))
func open_reveal():
	if g.world.verification_mode or g.world.sandbox or g.world.heroes.is_empty() or reduced_motion:
		return
	g.world.paused = true
	reveal_active = true
	deployment_serial += 1
	var serial = deployment_serial
	reveal = Panel.new()
	reveal.position = g.FIELD.position
	reveal.size = g.FIELD.size
	reveal.mouse_filter = Control.MOUSE_FILTER_STOP
	reveal.add_theme_stylebox_override("panel",style(Color(0.0,0.0,0.0,0.05),Color(0,0,0,0)))
	root.add_child(reveal)
	var novel: Array = []
	for h in g.world.heroes:
		var key = str(h.base.id)+":"+str(h.base.get("skin",""))
		if not h.base.id in known_before or (g.native_art.skin_rank(str(h.base.get("skin","")))>0 and not seen_appearances.has(key)):
			if not novel.any(func(a): return a.base.id==h.base.id and a.base.get("skin","")==h.base.get("skin","")):
				novel.append(h)
		seen_appearances[key] = true
		var marker = TextureRect.new()
		marker.texture = g.native_art.deal_texture()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marker.size = Vector2(44,48)
		marker.position = g.world._screen(h.p)-g.FIELD.position-marker.size/2.0
		reveal.add_child(marker)
		marker.modulate.a = 0.0
		marker.create_tween().tween_property(marker,"modulate:a",1.0,0.22)
	g.get_node("Battlefield").deployment_sealed = true
	g.get_node("Battlefield").refresh_frame()
	var timeline = reveal.create_tween()
	timeline.tween_interval(1.2)
	timeline.tween_callback(_reveal_burst.bind(serial,novel))

func _reveal_burst(serial: int,novel: Array):
	if serial!=deployment_serial or not is_instance_valid(reveal) or not reveal_active:
		return
	clear(reveal)
	g.get_node("Battlefield").deployment_sealed = false
	g.get_node("Battlefield").refresh_frame()
	for h in g.world.heroes:
		for i in range(6):
			var spark = TextureRect.new()
			spark.texture = g.native_art.icon("renown")
			spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spark.size = Vector2(12,12)
			spark.position = g.world._screen(h.p)-g.FIELD.position-Vector2(6,6)
			reveal.add_child(spark)
			var burst = spark.create_tween().set_parallel(true)
			burst.tween_property(spark,"position",spark.position+Vector2.from_angle(i*TAU/6.0)*36.0,0.45)
			burst.tween_property(spark,"modulate:a",0.0,0.45)
	var tween = reveal.create_tween()
	tween.tween_interval(0.45)
	tween.tween_callback(_show_discovery.bind(serial,novel))

func _show_discovery(serial: int,novel: Array):
	if serial!=deployment_serial or not is_instance_valid(reveal) or not reveal_active:
		return
	if novel.is_empty():
		close_reveal()
		return
	clear(reveal)
	var h = novel.pop_front()
	var panel = PanelContainer.new()
	panel.position = reveal.size/2.0-Vector2(132,181)
	panel.size = Vector2(264,362)
	panel.add_theme_stylebox_override("panel",style(Color("#202530"),RARITY_COLORS.get(str(h.base.get("rarity","Common")),GOLD)))
	reveal.add_child(panel)
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)
	var heading = label(col,"DISCOVERY",17,GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pic = TextureRect.new()
	pic.custom_minimum_size.y = 240
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture = g.native_art.inspection_texture(h.base.id)
	col.add_child(pic)
	var name = label(col,str(h.base.name),25,GOLD)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var desc = label(col,str(h.base.get("rarity","Common"))+" · "+str(h.base.get("skin","")).get_slice(":",1).capitalize(),15,MUTED)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var timeline = reveal.create_tween()
	timeline.tween_interval(1.5)
	timeline.tween_callback(_show_discovery.bind(serial,novel))

func close_reveal():
	deployment_serial += 1
	if is_instance_valid(reveal):
		reveal.queue_free()
	reveal_active = false
	g.get_node("Battlefield").deployment_sealed = false
	if g.world.mode=="battle":
		g.world.paused = DisplayServer.get_name()!="headless" and not DisplayServer.window_is_focused()
	g._refresh()

func show_outcome(won: bool):
	if is_instance_valid(outcome_panel):
		outcome_panel.queue_free()
	outcome_panel = Panel.new()
	outcome_panel.position = g.FIELD.position
	outcome_panel.size = g.FIELD.size
	outcome_panel.add_theme_stylebox_override("panel",style(Color(0.035,0.045,0.06,0.85),Color(0.4,0.4,0.45)))
	root.add_child(outcome_panel)
	var panel = PanelContainer.new()
	panel.size = Vector2(440,360)
	panel.position = (outcome_panel.size-panel.size)/2.0
	panel.add_theme_stylebox_override("panel",style(Color("#222228"),GOLD if won else Color("#b87878")))
	outcome_panel.add_child(panel)
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation",12)
	panel.add_child(col)
	var heading = label(col,"Stage cleared!" if won else "Attempt ended",30,GOLD if won else Color("#e6a1a1"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var stats = label(col,"%d / %d minions defeated
+%d Renown earned
Time: %02d:%02d"%[g.world.scheduled_kills,g.world._wave_slots(),g.world.earned,int(g.world.elapsed/60),int(g.world.elapsed)%60],20)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var caption = label(col,"Your rewards are retained. Prepare a fresh company for the next battle." if won else "Spend your Renown on upgrades before retrying.",16,MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(col,"Prepare next stage" if won else "Retry stage",g._start_clicked)
	button(col,"Continue to upgrades",_outcome_upgrades)

func _outcome_upgrades():
	g._start_clicked()
	show_page("Skill tree")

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
		g.get_node("Battlefield").deployment_sealed = false
		page = "Battle"
		overlay.hide()
		if g.world.mode in ["won","lost"]:
			show_outcome(g.world.mode=="won")
		last_key = ""
	elif g.world.mode=="prep" and old_mode in ["won","lost"]:
		if is_instance_valid(outcome_panel):
			outcome_panel.queue_free()
		map_selected = g.world.stage
		page = "Campaign" if old_mode=="won" and not g.world.sandbox else ("Developer" if g.world.sandbox else "Merchant")
		overlay.show()
		selected_uid = -1
		last_key = ""
	old_mode = g.world.mode
	var in_combat: bool = g.world.mode!="prep"
	root.get_node("Backdrop").visible = not in_combat
	var side = root.get_node("SidePanel")
	var sc = side.get_node("Scroll")
	var rail = sc.get_node("Rail")
	side.position = Vector2(910,80) if in_combat else Vector2(818,108)
	side.size = Vector2(230,668) if in_combat else Vector2(316,640)
	rail.custom_minimum_size.x = side.size.x-38
	rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size = side.size-Vector2(20,20)
	g.status.position = Vector2(12,48) if in_combat else Vector2(24,59)
	g.status.size = Vector2(1128,29) if in_combat else Vector2(1104,36)
	g.message.position = Vector2(12,721) if in_combat else Vector2(24,653)
	g.message.size = Vector2(888,39) if in_combat else Vector2(780,92)
	combat_controls.visible = g.world.mode=="battle"
	for name in nav:
		nav[name].disabled = g.world.mode!="prep"
		nav[name].visible = g.world.mode=="prep"
		nav[name].modulate = GOLD if name==page else Color.WHITE
	right_shop.visible = page=="Merchant" and g.world.mode=="prep"
	g.merchant_list.visible = "D-T2-3" in g.world.merchant_rules.stock.get("flags",[])
	right_common.visible = page in ["Merchant","Developer","Battle"] or g.world.mode!="prep"
	right_meta.visible = page in ["Campaign","Merchant","Collection"] and g.world.mode=="prep"
	g.start.visible = g.world.mode=="prep" and page in ["Merchant","Developer"]
	right_lab.visible = page=="Developer" and g.world.mode=="prep"
	right_battle.visible = g.world.mode=="battle" or page=="Merchant"
	g.pause_button.visible = g.world.mode=="battle"
	g.pause_button.disabled = reveal_active or g.world.mode!="battle"
	g.speed_button.visible = g.world.mode=="battle"
	g.speed_button.disabled = reveal_active
	g.speed_button.text = str(g.playback_speed)+"× speed"
	g.abandon_button.visible = g.world.mode=="battle"
	g.abandon_button.disabled = reveal_active
	tower_meter.visible = g.world.mode!="prep"
	wave_label.visible = g.world.mode!="prep"
	wave_bar.visible = g.world.mode!="prep"
	inspection_name.visible = g.world.mode=="battle"
	inspection_portrait.visible = g.world.mode=="battle"
	inspection_details.visible = g.world.mode=="battle"
	inspection_hp.visible = g.world.mode=="battle"
	inspection_charge.visible = g.world.mode=="battle"
	for key in g.spell_buttons:
		g.spell_buttons[key].visible = g.world.actions.known(g.world,key) and (g.world.mode=="prep" or key in g.world.actions.loadout(g.world))
	wave_label.text = ("PAUSED" if g.world.paused else ("BATTLE" if g.world.mode=="battle" else g.world.mode.to_upper()))+"  ·  "+stage_name(g.world.stage)
	wave_bar.max_value = maxf(1.0,float(g.world._wave_slots()))
	wave_bar.value = g.world.scheduled_kills
	if g.world.mode=="battle":
		refresh_battle_hud()
	else:
		hero_status.text = "Equip available spells before battle."
		clear_portrait_rows()
		var key = str([page,g.world.stage,g.world.mode,g.world.coins,g.world.owned,g.world.legacy_owned,g.world.discovered_heroes,g.world.owned_skins,g.world.renown,g.world.shards,g.world.queue,g.world.merchant_rules.stock.get("offers",[]),g.world.black_market.active,g.world.run_kills,g.world.class_kills,g.world.prestige,g.world.test_spell_nodes.size()])
		if key!=last_key:
			last_key = key
			if overlay.visible:
				rebuild()

func refresh_battle_hud():
	if not is_instance_valid(overlay) or g.world.mode!="battle":
		return
	var phase = "PAUSED" if g.world.paused else ("BOSS" if g.world.boss_spawned else ("FINAL SURGE" if g.world.spawned>=g.world._wave_slots()*0.85 else ("MID-WAVE" if g.world.spawned>=g.world._wave_slots()*0.3 else "OPENING")))
	wave_label.text = phase+" · "+stage_name(g.world.stage)
	wave_bar.max_value = maxf(1.0,float(g.world._wave_slots()))
	wave_bar.value = g.world.scheduled_kills
	var alive = g.world.heroes.filter(func(h): return h.hp>0 and h.summon=="").size()
	var captured = g.world.heroes.filter(func(h): return not ActorFields.read_field(h,"capture",{}).is_empty()).size()
	tower_meter.max_value = g.world._tower_max()
	tower_meter.value = g.world.tower_hp
	hero_status.text = "%d / %d defeated · %02d:%02d\n%d living · %d captured"%[g.world.scheduled_kills,g.world._wave_slots(),int(g.world.elapsed/60),int(g.world.elapsed)%60,alive,captured]
	for e in g.world.enemies:
		if e.boss and e.hp>0:
			hero_status.text += "\nBOSS · %d / %d HP"%[ceil(e.hp),ceil(e.max_hp)]
	refresh_portraits()
	refresh_inspection()

func inspect_point(p: Vector2):
	for h in g.world.heroes:
		if h.summon=="" and (h.hp>0 or not h.capture.is_empty()) and h.p.distance_to(p)<0.65:
			selected_uid = h.uid
			refresh_inspection()
			return

func select_inspection(uid: int):
	selected_uid = uid
	refresh_inspection()

func refresh_inspection():
	var selected: Variant = {}
	for h in g.world.heroes:
		if h.summon!="" or (h.hp<=0 and h.capture.is_empty()):
			continue
		if selected.is_empty():
			selected = h
		if h.uid==selected_uid:
			selected = h
			break
	inspection_portrait.visible = not selected.is_empty()
	inspection_hp.visible = not selected.is_empty()
	inspection_charge.visible = false
	if selected.is_empty():
		inspection_name.text = "No surviving heroes"
		inspection_details.text = ""
		return
	selected_uid = selected.uid
	inspection_name.text = str(selected.base.name)+" · "+str(selected.base.get("rarity","Common"))
	inspection_portrait.texture = g.native_art.inspection_texture(str(selected.base.id))
	inspection_hp.value = clampf(float(selected.hp)/float(selected.base.hp),0,1)
	inspection_details.text = "%d / %d HP · %s"%[ceil(selected.hp),ceil(selected.base.hp),str(selected.base.get("role",""))]
	if not selected.capture.is_empty():
		inspection_details.text = "Captured · %d/%d taps · %.1fs"%[int(selected.capture.progress),int(selected.capture.required),maxf(0.0,float(selected.capture.expires)-g.world.elapsed)]
		inspection_hp.value = float(selected.capture.progress)/maxf(1.0,float(selected.capture.required))
	var spec = g.world.balance.abilities.get(selected.base.id,{})
	if spec.get("trigger","")=="autoCharge":
		inspection_charge.visible = true
		inspection_charge.value = clampf(selected.charge/float(g.world.progression.special(g.world,selected.base.id).get("chargeSeconds",10)),0,1)

func clear_portrait_rows():
	if is_instance_valid(hero_portrait_list):
		clear(hero_portrait_list)
	portrait_rows.clear()

func rescue_portrait(uid: int):
	for h in g.world.heroes:
		if h.uid==uid and not h.capture.is_empty():
			if g.world.actions.press(g.world,h):
				g._refresh()
			return

func refresh_portraits():
	var alive: Dictionary = {}
	for h in g.world.heroes:
		if h.summon!="":
			continue
		var captured: bool = not h.capture.is_empty()
		if h.hp<=0 and not captured:
			continue
		alive[h.uid] = true
		if not portrait_rows.has(h.uid):
			var panel = PanelContainer.new()
			panel.add_theme_stylebox_override("panel",style(Color("#212632"),Color("#515260")))
			hero_portrait_list.add_child(panel)
			var row = HBoxContainer.new()
			panel.add_child(row)
			var pic = TextureRect.new()
			pic.custom_minimum_size = Vector2(40,48)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(pic)
			var details = VBoxContainer.new()
			details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(details)
			var name = button(details,str(h.base.name),select_inspection.bind(h.uid))
			name.custom_minimum_size.y = 25
			name.clip_text = true
			name.add_theme_font_size_override("font_size",13)
			var health = ProgressBar.new()
			health.custom_minimum_size.y = 7
			health.show_percentage = false
			health.max_value = 1.0
			details.add_child(health)
			var state = label(details,"",12)
			var rescue = button(row,"Rescue",rescue_portrait.bind(h.uid))
			rescue.custom_minimum_size = Vector2(56,34)
			rescue.add_theme_font_size_override("font_size",12)
			portrait_rows[h.uid] = {"panel":panel,"pic":pic,"health":health,"state":state,"rescue":rescue}
		var record: Dictionary = portrait_rows[h.uid]
		var hp: float = clampf(float(h.hp)/maxf(0.01,float(h.base.hp)),0.0,1.0)
		var frame: int = 9+int(g.world.elapsed*6.0)%2 if captured else (11 if h.rescue_until>g.world.elapsed else int(g.world.elapsed*3.0+h.uid)%2)
		if not captured and hp<0.25 and h.rescue_until<=g.world.elapsed:
			frame = 6
		record.pic.texture = g.native_art.sprite(str(h.base.id),frame,g.native_art.skin_rank(str(h.base.get("skin",""))))
		record.pic.modulate = Color("#d48e8e") if hp<0.25 and not captured else (Color("#e4cba2") if hp<0.5 and not captured else Color.WHITE)
		record.health.value = hp
		record.state.text = ("%d/%d rescue"%[int(h.capture.progress),int(h.capture.required)]) if captured else ("%d HP"%ceil(h.hp))
		record.rescue.visible = captured
		record.rescue.disabled = g.world.paused or (captured and int(h.capture.required)==0)
	for uid in portrait_rows.keys():
		if not alive.has(uid):
			portrait_rows[uid].panel.queue_free()
			portrait_rows.erase(uid)

func load_visual_settings():
	var cfg = ConfigFile.new()
	if cfg.load("user://visual_settings.cfg")==OK:
		reduced_motion = bool(cfg.get_value("visual","reduced_motion",false))
		g.get_node("Battlefield").effects_enabled = bool(cfg.get_value("visual","extra_effects",true))
		g.get_node("Battlefield").floating_damage = bool(cfg.get_value("visual","damage_numbers",true))
		g.native_art.browser_art = bool(cfg.get_value("visual","browser_art",true))

func store_visual_settings():
	var cfg = ConfigFile.new()
	cfg.set_value("visual","reduced_motion",reduced_motion)
	cfg.set_value("visual","extra_effects",g.get_node("Battlefield").effects_enabled)
	cfg.set_value("visual","damage_numbers",g.get_node("Battlefield").floating_damage)
	cfg.set_value("visual","browser_art",g.native_art.browser_art)
	cfg.save("user://visual_settings.cfg")

func _setting_toggle(on: bool,key: String):
	match key:
		"motion": reduced_motion = on
		"effects": g.get_node("Battlefield").effects_enabled = on
		"numbers": g.get_node("Battlefield").floating_damage = on
		"browser":
			g.native_art.browser_art = on
			g.get_node("Battlefield/Terrain").queue_redraw()
			rebuild()
	store_visual_settings()

func show_settings():
	if not is_instance_valid(settings_dialog):
		settings_dialog = AcceptDialog.new()
		settings_dialog.title = "Visual settings"
		settings_dialog.ok_button_text = "Done"
		g.add_child(settings_dialog)
		var col = VBoxContainer.new()
		col.custom_minimum_size = Vector2(365,150)
		settings_dialog.add_child(col)
		label(col,"Presentation preferences",20,GOLD)
		var options = [["Reduced interface motion","motion",reduced_motion],["Extra atmosphere and combat particles","effects",g.get_node("Battlefield").effects_enabled],["Floating damage and healing numbers","numbers",g.get_node("Battlefield").floating_damage],["Original browser artwork","browser",g.native_art.browser_art]]
		for option in options:
			var cb = CheckButton.new()
			cb.text = str(option[0])
			cb.button_pressed = bool(option[2])
			cb.toggled.connect(_setting_toggle.bind(str(option[1])))
			col.add_child(cb)
		label(col,"These preferences do not change gameplay.",13,MUTED)
	settings_dialog.popup_centered(Vector2i(430,220))

func _menu_visual_event(kind: String,_position: Vector2,data: Dictionary):
	if g.world.verification_mode or kind not in ["prestige","skin_box"]:
		return
	if is_instance_valid(ritual_panel):
		ritual_panel.queue_free()
	var panel = PanelContainer.new()
	ritual_panel = panel
	panel.position = g.FIELD.get_center()-Vector2(200,140)
	panel.size = Vector2(400,280)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel",style(Color("#202530"),GOLD))
	root.add_child(panel)
	var col = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)
	var title = label(col,"PRESTIGE" if kind=="prestige" else "SKIN LOOT BOX",24,GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture = TextureRect.new()
	picture.custom_minimum_size = Vector2(120,120)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = g.native_art.icon("prestige" if kind=="prestige" else "box")
	col.add_child(picture)
	var sub = label(col,"New legacy begins" if kind=="prestige" else "Opening...",17,MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.modulate.a = 0.0
	var tween = panel.create_tween()
	tween.tween_property(panel,"modulate:a",1.0,0.01 if reduced_motion else 0.18)
	if kind=="skin_box":
		var skin_id = str(data.skin)
		var hero_id = skin_id.get_slice(":",0)
		var rank = g.native_art.skin_rank(skin_id)
		var final_art: Texture2D = g.native_art.sprite(hero_id,0,rank)
		tween.tween_interval(0.0 if reduced_motion else 0.45)
		tween.tween_callback(func():
			if is_instance_valid(picture):
				picture.texture = final_art
				sub.text = skin_id.replace(":"," · ").capitalize()+(" (duplicate)" if bool(data.duplicate) else " unlocked")
		)
	else:
		sub.text = "Prestige %d · new legacy begins"%int(data.prestige)
	tween.tween_interval(0.75 if reduced_motion else (1.35 if kind=="prestige" else 1.1))
	tween.tween_property(panel,"modulate:a",0.0,0.01 if reduced_motion else 0.25)
	tween.tween_callback(panel.queue_free)
	if not reduced_motion:
		for i in range(12):
			var spark = TextureRect.new()
			spark.texture = g.native_art.icon("shard" if kind=="prestige" else "renown")
			spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			spark.size = Vector2(18,18)
			spark.position = Vector2(191,115)
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			panel.add_child(spark)
			var direction = Vector2.from_angle(float(i)*TAU/12.0)
			var motion = spark.create_tween().set_parallel(true)
			motion.tween_property(spark,"position",spark.position+direction*105.0,0.75)
			motion.tween_property(spark,"modulate:a",0.0,0.75)
			motion.chain().tween_callback(spark.queue_free)
