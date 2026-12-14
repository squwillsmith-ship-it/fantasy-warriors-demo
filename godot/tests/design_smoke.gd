extends SceneTree
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,label: String):
	if not ok:
		failures.append(label)
		push_error(label)
func _run():
	var g = load("res://main.tscn").instantiate()
	g.world.verification_mode = true
	root.add_child(g)
	g.set_physics_process(false)
	check(g.native_art.textures.has("title") and g.native_art.textures.has("field") and g.native_art.textures.has("portrait_knight"),"Imported native atlas assets loaded")
	check(g.native_art.textures.title is AtlasTexture and g.native_art.textures.tower is AtlasTexture and g.native_art.upgrade_icons.size()==435,"Active original artwork and 435 upgrade tiles")
	check(g.native_ui.page=="Home" and g.native_ui.overlay.visible,"Native title menu")
	for page in ["Campaign","Merchant","Skill tree","Collection","Developer"]:
		g.native_ui.show_page(page)
		check(g.native_ui.page==page and g.native_ui.body.get_child_count()>0,"Native screen "+page)
	g.native_ui.show_page("Skill tree")
	for category in range(4):
		g.native_ui.tree_change(category)
		check(g.native_ui.body.get_child_count()>=3,"Skill graph category "+str(category))
	g.native_ui.tree_change(0)
	var first_tile = g.native_ui.graph_buttons["D-T1-1"]
	g.native_ui.select_node("D-T1-1")
	check(g.native_ui.graph_buttons["D-T1-1"]==first_tile,"Skill selection retains tile instances")
	check(first_tile.icon==g.native_art.upgrade_art("D-T1-1"),"Stable skill artwork mapping")
	var persistent_tree = g.native_ui.body
	g.native_ui.show_page("Campaign")
	g.native_ui.show_page("Skill tree")
	check(g.native_ui.body==persistent_tree and g.native_ui.pages.size()==6,"Persistent editor-visible page scenes")
	check(g.native_ui.tree_selected=="D-T1-1","Connected skill tile inspection")
	g.native_ui.show_page("Merchant")
	check(g.world.catalog.skills.ordinary.size()==403 and g.world.catalog.skills.legacy.size()==32,"Redesigned catalogue")
	check(g.world.balance.heroes.size()==15 and g.world.heroes_by_id.hunter.name=="Bounty Hunter","Roster identity")
	check(g.world.coins==2 and g.world.slots_left==1,"Opening economy")
	check(not g.world.progression.nodes.has("R-KNI-A") and not g.world.progression.nodes.has("O-1-K-A1"),"Retired IDs excluded")
	for id in g.world.progression.nodes:
		check(g.world.progression.supported(id),"Registered "+id)
	g.world.renown=1000
	g.world._purchase("D-T1-1")
	g.world._purchase("D-T1-2")
	g.world._purchase("D-T1-3")
	g.world._purchase("D-T1-4")
	check(g.world._slot_cap()==2 and g.world._coin_cap()==4 and g.world.merchant_rules.stock.free==1,"Recruit trunk economy")
	check(g.world.merchant_rules.allowed("individual") and not g.world.merchant_rules.allowed("box") and not g.world.merchant_rules.allowed("golden"),"Tier wares")
	g.world.run_highest=1
	check(not g.world.progression.can_gateway(g.world,1),"Kill quest mandatory")
	g.world.run_kills=50
	var old_renown=g.world.renown
	g.world._open_gateway(1)
	check(g.world.gateways==[2] and g.world.renown==old_renown and g.world._coin_cap()==6,"Free gated Outlaw")
	g.world._buy_offer(0)
	g.world._start_or_continue()
	old_renown=g.world.renown
	g.world._abandon()
	check(g.world.renown==old_renown,"Abandon no progression floor")
	g.world._start_or_continue()
	g.world._buy_offer(0)
	g.world._start_or_continue()
	old_renown=g.world.renown
	g.world._finish(false)
	check(g.world.renown==old_renown+5,"Resolved defeat floor")
	g.world._start_or_continue()
	g._toggle_test(true)
	g.world.test_spell_nodes=g.world.progression.nodes.keys()
	for i in range(15):
		g.hero_picker.select(i)
		g._queue_test()
	g.world._start_or_continue()
	check(g.world.heroes.size()==15 and g.world.design_rules.eggs.size()==1,"All heroes and Dragon Egg")
	check(g.native_ui.page=="Battle" and not g.native_ui.overlay.visible and g.native_ui.nav["Merchant"].disabled,"Battle HUD and navigation lock")
	for h in g.world.heroes:
		h.p=Vector2.ZERO
	for i in range(12):
		var e=g.world._spawn(false)
		e.p=Vector2(1.0+i*0.1,0.0)
		e.hp=100000.0
		e.max_hp=100000.0
	var enemy=g.world.enemies[0]
	var hunter=g.world.heroes[3]
	g.world._hero_special(hunter,100.0)
	check(g.world.design_rules.marked(g.world,enemy) and g.world.design_rules.mark_value(g.world,enemy,"amp")>=0.25,"Bounty mark and additive amplification")
	g.world.design_rules.death(g.world,enemy)
	check(g.world.bounty_earned==1,"Marked kill earns coin")
	for h in g.world.heroes.duplicate():
		if h.base.id=="necromancer":
			g.world._beam(h,enemy,0.2)
		else:
			g.world._basic_attack(h,enemy)
			g.world._hero_special(h,100.0)
	var priest=g.world.heroes[8]
	priest.casts=2
	g.world._hero_special(priest,100.0)
	check(g.world.heroes.any(func(h): return h.summon=="spectral"),"Heavenly Army")
	g.world.elapsed=31
	g.world._step_effects(0.1)
	check(g.world.heroes.any(func(h): return h.summon=="young_dragon"),"Egg hatches")
	g.world._abandon()
	g.world._start_or_continue()
	g._toggle_test(false)
	g.world._prepare()
	g.world.prestige=3
	g.world.owned=["D-H-H-11","D-H-H-15","D-H-H-23","D-H-H-24"]
	g.world._buy_offer(0)
	g.world._start_or_continue()
	g.world.bounty_earned=4
	g.world._finish(false)
	g.world._start_or_continue()
	check(g.world.black_market.active and g.world.black_market.offers.size()==3 and g.world.prep_bonus==4,"Earned Black Market")
	var snapshot=g.world._preparation_snapshot()
	g.world.black_market.reset()
	check(g.world._restore_preparation(snapshot) and g.world.black_market.active and g.world.prep_bonus==4,"Market preparation restored")
	g.world._reroll_shop()
	check(g.world.black_market.returned and not g.world.black_market.active,"One-way ordinary merchant return")
	g.queue_free()
	if failures.is_empty():
		print("Native design milestone checks passed")
		quit(0)
	else:
		print("Native design milestone failures: ",failures)
		quit(1)
