extends SceneTree
# Isolated sustained combat stress. Uses the real simulation and explicit spawn
# APIs, not scripted outcomes. Both candidate and baseline run the same fixtures.
const DT: float = 1.0/60.0
const STEPS: int = 1200
const COUNTS = [100,250,500]
func _initialize():
	call_deferred("_run")

func fixture(count: int):
	var g = load("res://core/battle_world.gd").new()
	g.verification_mode = true
	g.simulation_mode = true
	if "reconcile_test_arrays" in g:
		g.reconcile_test_arrays = false
	if not g.initialize_catalogue():
		return null
	g.initialize_session()
	g.sandbox = true
	g.stage = 10
	g.rng.seed = 88421
	g.test_spell_nodes = g.progression.nodes.keys()
	g._prepare(false)
	for i in range(24):
		g.queue.append(g.balance.heroes[i%15].id)
	g._start_or_continue()
	g.tower_hp = 1000000000.0
	for h in g.heroes:
		h.hp = 1000000.0
	for i in range(count):
		var e = g._spawn(false,"basic")
		e.p = Vector2(g.rng.randf_range(-13.0,13.0),g.rng.randf_range(-8.0,8.0))
		e.hp = 1000000.0
		e.max_hp = e.hp
		e.damage = 0.0
	g.spawned = g._wave_slots()
	g.boss_spawned = true
	return g

func percentile(samples: Array,q: float) -> float:
	return float(samples[mini(samples.size()-1,ceili(samples.size()*q)-1)])/1000.0

func _run():
	var reports: Array = []
	for count in COUNTS:
		var g = fixture(count)
		if g==null or g.mode!="battle":
			push_error("Stress fixture failed")
			quit(1)
			return
		var samples: Array = []
		var start_mem: int = OS.get_static_memory_usage()
		var peak_mem: int = start_mem
		var peak_actors: int = 0
		var completed: int = 0
		var total_us: int = 0
		for i in range(STEPS):
			var start = Time.get_ticks_usec()
			g._physics_process(DT)
			var duration = Time.get_ticks_usec()-start
			total_us += duration
			samples.append(duration)
			completed += 1
			if i%60==0:
				peak_mem = maxi(peak_mem,OS.get_static_memory_usage())
				peak_actors = maxi(peak_actors,g.enemies.size()+g.heroes.size())
			if g.mode!="battle":
				push_error("Stress battle ended early at "+str(completed))
				quit(1)
				return
		samples.sort()
		var end_mem: int = OS.get_static_memory_usage()
		var report = {"enemies_initial":count,"heroes_initial":24,"steps":completed,"simulation_seconds":g.elapsed,"mean_ms":float(total_us)/completed/1000.0,"p50_ms":percentile(samples,0.5),"p95_ms":percentile(samples,0.95),"p99_ms":percentile(samples,0.99),"peak_actors_sampled":peak_actors,"static_memory_start":start_mem,"static_memory_end":end_mem,"static_memory_peak_sampled":maxi(peak_mem,end_mem),"final_enemies":g.enemies.size(),"final_heroes":g.heroes.size()}
		reports.append(report)
		print("CROWD_CASE "+JSON.stringify(report))
		g.shutdown()
		g = null
		await process_frame
	print("CROWD_STRESS "+JSON.stringify(reports))
	quit(0)
