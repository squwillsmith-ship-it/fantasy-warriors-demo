extends SceneTree
# Runs the extracted authoritative world without any scene nodes, textures or Controls.
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)
func _run():
	var world = load("res://core/battle_world.gd").new()
	world.verification_mode = true
	world.simulation_mode = true
	check(world.initialize_catalogue(),"Standalone catalogue")
	for hero in world.balance.heroes:
		check(ResourceLoader.exists("res://combat/heroes/"+str(hero.id)+".gd"),"Dedicated class module "+str(hero.id))
	world.rng.seed = 4197
	world.initialize_session()
	check(world.mode=="prep" and world.coins==2 and world._slot_cap()==1,"Headless initial state")
	world._buy_offer(0)
	check(world.queue.size()==1,"Headless purchase")
	world._start_or_continue()
	check(world.mode=="battle" and world.heroes.size()==1 and not world.paused,"Headless deploy")
	check(world.heroes[0] is RefCounted and world.heroes[0].has("hp"),"Typed hero state")
	var test_actor = world.heroes[0]
	test_actor.casts = 42
	check(test_actor.read("casts",0)==42 and not test_actor.has("test_extension") and test_actor.read("test_extension",0)==0,"Declared effect state; unknown fields absent")
	for i in range(120):
		world._physics_process(1.0/60.0)
	check(world.elapsed>0 and world.spawned>0,"Headless physics")
	check(world.enemies[0] is RefCounted,"Typed enemy state")
	check(world.progression.compile_count==1,"Stable loadout compiled once across ticks")
	world._finish(false)
	check(world.renown>=5,"Headless reward transaction")
	world._start_or_continue()
	check(world.mode=="prep","Headless continuation")
	world.renown=1000
	world._purchase("D-T1-1")
	check(world._owns("D-T1-1") and world._slot_cap()==2,"Headless progression")
	world._toggle_test(true)
	world._queue_test("mage")
	world._queue_test("necromancer")
	world._start_or_continue()
	check(world.heroes.size()==2,"Headless developer deployment")
	for i in range(60):
		world._physics_process(1.0/60.0)
	check(not world.in_combat_tick and not world.progression.tick_active,"Tick scope released")
	check(world.progression.compile_count>=2,"Loadout recompiled after changing upgrades")
	check(root.get_child_count()==0,"No gameplay scene nodes created")
	if failures.is_empty():
		print("Standalone architecture verification passed")
		quit(0)
	else:
		print("Architecture failures: ",failures)
		quit(1)
