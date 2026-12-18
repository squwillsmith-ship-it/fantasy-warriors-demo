extends SceneTree
# Behavioural acceptance of the browser v1.20.1 combat and game-flow contract.
const World = preload("res://core/battle_world.gd")
const Movement = preload("res://combat/arcade_movement.gd")
const DT = 1.0/60.0
var failures: Array[String] = []
func _initialize():
	call_deferred("_run")

func check(ok: bool,description: String):
	if not ok:
		failures.append(description)
		push_error(description)

func fixture():
	var w = World.new()
	w.verification_mode = true
	w.simulation_mode = true
	w.initialize_catalogue()
	w.initialize_session()
	w.rng.seed = 92348
	w.sandbox = true
	w._prepare(false)
	return w

func run_steps(w,n: int):
	for i in range(n):
		w._physics_process(DT)

func _run():
	var w = fixture()
	var half: Vector2 = w.FIELD.size/w.SCALE/2.0
	# Fixed aspect geometry from game-render.js.
	check(is_equal_approx(half.y*2.0,19.5) and is_equal_approx(half.x*2.0,29.25),"Browser arena world dimensions")
	for i in range(8):
		w._queue_test("knight")
	w._start_or_continue()
	var first = Vector2(w.heroes[0].p)
	for h in w.heroes:
		check(Movement.legal(h.p,h.radius,half) and h.p.length()>=1.8 and h.p.length()<=7.2,"Random legal deployment in browser annulus")
		for other in w.heroes:
			if other.uid<h.uid:
				check(h.p.distance_to(other.p)>=0.95,"Nonoverlapping deployment")
	check(absf(first.y)>0.001,"Not fixed angle at deployment")
	w._prepare(false)
	w._queue_test("knight")
	w._start_or_continue()
	var h = w.heroes[0]
	h.p = Vector2(-4,0)
	w.spawned = w._wave_slots()
	w.boss_wait = -1000.0
	run_steps(w,120)
	check(h.p.distance_to(Vector2(-4,0))>0.15 and h.p.distance_to(Vector2(-4,0))<1.5,"Idle patrol is local and moving")
	var e = w._spawn(false,"basic")
	h.p = Vector2(-3,0)
	e.p = Vector2(3,0)
	e.speed = 0.0
	e.damage = 0.0
	e.hp = 1000.0
	e.max_hp = 1000.0
	for i in range(420):
		w._physics_process(DT)
		check(not Movement.near_tower(h.p,h.radius),"Hero cannot traverse tower footprint")
	check(h.p.distance_to(e.p)<1.3,"Hero navigates around solid tower to its committed target")
	var nearby = w._spawn(false,"basic")
	nearby.p = h.p+Vector2(0.0,0.5)
	var committed = w._hero_target(h)
	check(committed==e,"Existing target commitment is preserved")
	w._remove_enemy(nearby)
	# Explicit wind-up: no instant basic attack when a target enters reach.
	h.p = Vector2(4,0)
	e.p = Vector2(4.9,0)
	h.cd = 0.0
	h.windup = 0.0
	h.charge = 0.0
	var health = e.hp
	w._physics_process(DT)
	check(e.hp==health and h.windup>0,"Hero first attack winds up")
	run_steps(w,28)
	check(e.hp<health and h.basic_count>0,"Wound-up attack resolves")
	# Separation works even for coincident positions.
	h.p = Vector2(5,4)
	e.p = h.p
	Movement.separate(w,w.heroes,w.enemies,w.elapsed)
	check(e.p.distance_to(h.p)>0.3,"Nearby actor separation works")
	w._prepare(false)
	w.mode = "battle"
	w.spawned = w._wave_slots()
	w.boss_wait = -1000.0
	var foe = w._spawn(false,"basic")
	foe.p = Vector2(1.65,0.0)
	foe.cd = 0.0
	foe.speed = 0.0
	var before = w.tower_hp
	run_steps(w,20)
	check(w.tower_hp==before,"First minion tower contact waits for wind-up")
	run_steps(w,25)
	check(w.tower_hp<before,"Enemy can attack tower perimeter")
	w._prepare(false)
	w._queue_test("archer")
	w._start_or_continue()
	var archer = w.heroes[0]
	archer.p = Vector2(5,0)
	w.spawned = w._wave_slots()
	w.boss_wait = -1000.0
	var distant = w._spawn(false,"basic")
	distant.speed = 0.0
	distant.damage = 0.0
	distant.hp = 10000
	distant.p = Vector2(5+float(archer.base.range)*0.8,0)
	archer.velocity = Vector2.ZERO
	run_steps(w,60)
	check(archer.p.distance_to(Vector2(5,0))<0.05,"Ranged hero holds ground while attacking")
	w.shutdown()
	# UI acceptance through actual scene controls; temporary private save path.
	var game = load("res://main.tscn").instantiate()
	game.world.verification_mode = true
	game.world.save_path = "user://browser_playfeel_fixture.json"
	root.add_child(game)
	game.set_physics_process(false)
	var ui = game.native_ui
	var world = game.world
	check(game.native_art.browser_textures.size()==13,"Original browser art loads")
	ui.show_page("Campaign")
	ui.select_stage(1)
	check(ui.page=="Merchant","Current map region opens merchant directly")
	world._buy_offer(0)
	game._start_clicked()
	check(ui.page=="Battle" and game.speed_button.visible and ui.combat_controls.visible,"Purchase to battle flow")
	game._cycle_speed()
	check(game.playback_speed==2,"2x playback")
	game._cycle_speed()
	check(game.playback_speed==4,"4x playback")
	var clock = world.elapsed
	game._physics_process(DT)
	check(is_equal_approx(world.elapsed-clock,DT*4),"Speed uses four fixed steps")
	world._toggle_pause()
	clock = world.elapsed
	game._physics_process(DT)
	check(world.elapsed==clock,"Pause also freezes accelerated simulation")
	world._toggle_pause()
	world._finish(false)
	check(is_instance_valid(ui.outcome_panel) and ui.page=="Battle","Persistent loss summary")
	ui._outcome_upgrades()
	check(world.mode=="prep" and ui.page=="Skill tree" and world.renown>=5,"Reward and direct upgrades action")
	ui.show_page("Merchant")
	world._buy_offer(0)
	# Exercise real-time paid pack flow, but only against the dedicated test save.
	world.verification_mode = false
	game._start_clicked()
	check(world.paused and ui.reveal_active and game.get_node("Battlefield").deployment_sealed,"Paid deployment starts sealed and paused")
	await create_timer(1.9).timeout
	check(not game.get_node("Battlefield").deployment_sealed,"Pack burst reveals deployed company")
	await create_timer(2.1).timeout
	check(not world.paused and not ui.reveal_active,"Reveal automatically resumes the battle")
	world.verification_mode = true
	game.queue_free()
	await process_frame
	for suffix in ["",".tmp",".bak"]:
		var path = "user://browser_playfeel_fixture.json"+suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if failures.is_empty():
		print("Browser gameplay restoration verification passed")
		quit(0)
	else:
		print("Browser restoration failures: ",failures)
		quit(1)
