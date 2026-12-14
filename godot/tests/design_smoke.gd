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
	g.verification_mode = true
	root.add_child(g)
	g.set_physics_process(false)
	check(g.native_art.textures.has("title") and g.native_art.textures.has("field") and g.native_art.textures.has("portrait_knight"),"Interim WebP assets decoded")
	check(g.native_ui.page=="Home" and g.native_ui.overlay.visible,"Native title menu")
	for page in ["Campaign","Merchant","Skill tree","Collection","Developer"]:
		g.native_ui.show_page(page)
		check(g.native_ui.page==page and g.native_ui.body.get_child_count()>0,"Native screen "+page)
	g.native_ui.show_page("Skill tree")
	for category in range(4):
		g.native_ui.tree_change(category)
		check(g.native_ui.body.get_child_count()>=3,"Skill graph category "+str(category))
	g.native_ui.tree_change(0)
	g.native_ui.select_node("D-T1-1")
	check(g.native_ui.tree_selected=="D-T1-1","Connected skill tile inspection")
	g.native_ui.show_page("Merchant")
	check(g.catalog.skills.ordinary.size()==403 and g.catalog.skills.legacy.size()==32,"Redesigned catalogue")
	check(g.balance.heroes.size()==15 and g.heroes_by_id.hunter.name=="Bounty Hunter","Roster identity")
	check(g.coins==2 and g.slots_left==1,"Opening economy")
	check(not g.progression.nodes.has("R-KNI-A") and not g.progression.nodes.has("O-1-K-A1"),"Retired IDs excluded")
	for id in g.progression.nodes:
		check(g.progression.supported(id),"Registered "+id)
	g.renown=1000
	g._purchase("D-T1-1")
	g._purchase("D-T1-2")
	g._purchase("D-T1-3")
	g._purchase("D-T1-4")
	check(g._slot_cap()==2 and g._coin_cap()==4 and g.merchant_rules.stock.free==1,"Recruit trunk economy")
	check(g.merchant_rules.allowed("individual") and not g.merchant_rules.allowed("box") and not g.merchant_rules.allowed("golden"),"Tier wares")
	g.run_highest=1
	check(not g.progression.can_gateway(g,1),"Kill quest mandatory")
	g.run_kills=50
	var old_renown=g.renown
	g._open_gateway(1)
	check(g.gateways==[2] and g.renown==old_renown and g._coin_cap()==6,"Free gated Outlaw")
	g._buy_offer(0)
	g._start_or_continue()
	old_renown=g.renown
	g._abandon()
	check(g.renown==old_renown,"Abandon no progression floor")
	g._start_or_continue()
	g._buy_offer(0)
	g._start_or_continue()
	old_renown=g.renown
	g._finish(false)
	check(g.renown==old_renown+5,"Resolved defeat floor")
	g._start_or_continue()
	g._toggle_test(true)
	g.test_spell_nodes=g.progression.nodes.keys()
	for i in range(15):
		g.hero_picker.select(i)
		g._queue_test()
	g._start_or_continue()
	check(g.heroes.size()==15 and g.design_rules.eggs.size()==1,"All heroes and Dragon Egg")
	check(g.native_ui.page=="Battle" and not g.native_ui.overlay.visible and g.native_ui.nav["Merchant"].disabled,"Battle HUD and navigation lock")
	for h in g.heroes:
		h.p=Vector2.ZERO
	for i in range(12):
		var e=g._spawn(false)
		e.p=Vector2(1.0+i*0.1,0.0)
		e.hp=100000.0
		e.max_hp=100000.0
	var enemy: Dictionary=g.enemies[0]
	var hunter: Dictionary=g.heroes[3]
	g._hero_special(hunter,100.0)
	check(g.design_rules.marked(g,enemy) and g.design_rules.mark_value(g,enemy,"amp")>=0.25,"Bounty mark and additive amplification")
	g.design_rules.death(g,enemy)
	check(g.bounty_earned==1,"Marked kill earns coin")
	for h in g.heroes.duplicate():
		if h.base.id=="necromancer":
			g._beam(h,enemy,0.2)
		else:
			g._basic_attack(h,enemy)
			g._hero_special(h,100.0)
	var priest: Dictionary=g.heroes[8]
	priest.casts=2
	g._hero_special(priest,100.0)
	check(g.heroes.any(func(h): return h.summon=="spectral"),"Heavenly Army")
	g.elapsed=31
	g._step_effects(0.1)
	check(g.heroes.any(func(h): return h.summon=="young_dragon"),"Egg hatches")
	g._abandon()
	g._start_or_continue()
	g._toggle_test(false)
	g._prepare()
	g.prestige=3
	g.owned=["D-H-H-11","D-H-H-15","D-H-H-23","D-H-H-24"]
	g._buy_offer(0)
	g._start_or_continue()
	g.bounty_earned=4
	g._finish(false)
	g._start_or_continue()
	check(g.black_market.active and g.black_market.offers.size()==3 and g.prep_bonus==4,"Earned Black Market")
	var snapshot=g._preparation_snapshot()
	g.black_market.reset()
	check(g._restore_preparation(snapshot) and g.black_market.active and g.prep_bonus==4,"Market preparation restored")
	g._reroll_shop()
	check(g.black_market.returned and not g.black_market.active,"One-way ordinary merchant return")
	g.queue_free()
	if failures.is_empty():
		print("Native design milestone checks passed")
		quit(0)
	else:
		print("Native design milestone failures: ",failures)
		quit(1)
