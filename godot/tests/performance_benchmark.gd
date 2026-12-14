extends SceneTree
# Same source is run against the frozen baseline and candidate in the same CI job.
# Synthetic combat stress workloads; no balance changes or production save access.
const STEPS = 480
const REPEATS = 3
const DT = 1.0/60.0
const SAVE_PATH = "user://performance_fixture.json"
func _initialize():
	call_deferred("_run")
func round_value(v: float) -> float:
	return snappedf(v,0.000001)
func signature(g) -> String:
	var actors: Array = []
	for h in g.heroes:
		actors.append([h.uid,h.base.id,h.summon,round_value(h.hp),round_value(h.p.x),round_value(h.p.y),round_value(h.cd),round_value(h.charge),read_field(h,"target_uid",-1),read_field(h,"casts",0),read_field(h,"capture",{}).size(),read_field(h,"owner",-1)])
	var foes: Array = []
	for e in g.enemies:
		foes.append([e.uid,round_value(e.hp),round_value(e.p.x),round_value(e.p.y),round_value(e.cd),read_field(e,"phase",0),read_field(e,"last_owner",-1),read_field(e,"statuses",[]).size(),read_field(e,"bounty_marks",[]).size()])
	return JSON.stringify([g.mode,g.rng.state,g.kills,g.earned,g.renown,g.scheduled_kills,round_value(g.tower_hp),actors,foes,g.shots.size(),g.totems.size()]).sha256_text()
func fixture(stage: int,hero_count: int,enemy_count: int,upgraded: bool,with_ui: bool):
	var g = load("res://main.tscn").instantiate()
	g.verification_mode = true
	root.add_child(g)
	g.set_physics_process(false)
	g.sandbox = true
	g.stage = stage
	g.rng.seed = 246813579
	g.test_spell_nodes = g.progression.nodes.keys() if upgraded else []
	g._prepare(false)
	for i in range(hero_count):
		g.queue.append(g.balance.heroes[i%g.balance.heroes.size()].id if upgraded else g.balance.heroes[i%3].id)
	g._start_or_continue()
	g.simulation_mode = not with_ui
	g.tower_hp = 1000000.0
	for h in g.heroes:
		h.hp = 10000.0
	for i in range(enemy_count):
		var e = g._spawn(false,"basic")
		e.p = Vector2(g.rng.randf_range(-13.0,13.0),g.rng.randf_range(-8.0,8.0))
		e.hp = 1000.0 if upgraded else 150.0
		e.max_hp = e.hp
		e.damage = 0.0
	g.spawned = g._wave_slots()
	g.boss_spawned = true
	return g
func battle_case(name: String,stage: int,heroes: int,enemies: int,upgraded: bool,ui: bool) -> Dictionary:
	var times: Array = []
	var sig = ""
	for rep in range(REPEATS):
		var g = fixture(stage,heroes,enemies,upgraded,ui)
		for i in range(60):
			g._physics_process(DT)
		var start = Time.get_ticks_usec()
		for i in range(STEPS):
			g._physics_process(DT)
		var ms = float(Time.get_ticks_usec()-start)/1000.0
		times.append(ms)
		var current = signature(g)
		if rep==0:
			sig = current
		elif current!=sig:
			push_error("Non-deterministic fixture "+name)
			quit(1)
		g.queue_free()
		await process_frame
	times.sort()
	return {"name":name,"steps":STEPS,"heroes_initial":heroes,"enemies_initial":enemies,"median_ms":times[1],"samples_ms":times,"digest":sig}
func remove_files():
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(SAVE_PATH+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+suffix))
func disk_case() -> Dictionary:
	var times: Array = []
	var sig = ""
	for rep in range(REPEATS):
		remove_files()
		var g = fixture(1,1,1,false,false)
		g.sandbox = false
		g.save_path = SAVE_PATH
		g.verification_mode = false
		g._save_progress()
		var start = Time.get_ticks_usec()
		for i in range(24):
			for j in range(8):
				var e = g._spawn(false,"basic")
				e.hp = 0.0
			g._physics_process(DT)
		times.append(float(Time.get_ticks_usec()-start)/1000.0)
		var current = signature(g)
		var saved = g.save_io.read(SAVE_PATH)
		if saved==null or int(saved.renown)!=g.renown:
			push_error("Save not current at tick boundary")
			quit(1)
		if rep==0:
			sig = current
		elif current!=sig:
			push_error("Disk fixture differs")
			quit(1)
		g.verification_mode = true
		g.queue_free()
		await process_frame
		remove_files()
	times.sort()
	return {"name":"batched_reward_saves","steps":24,"rewards":192,"median_ms":times[1],"samples_ms":times,"digest":sig}
func _run():
	var report: Array = []
	report.append(await battle_case("early_combat_ui",1,3,24,false,true))
	report.append(await battle_case("late_combat_core",10,24,96,true,false))
	report.append(await battle_case("late_combat_ui",10,24,96,true,true))
	report.append(await battle_case("stress_combat_ui",10,36,150,true,true))
	report.append(await disk_case())
	print("PERFORMANCE_REPORT "+JSON.stringify(report))
	quit(0)

func read_field(record: Variant,key: Variant,fallback: Variant=null) -> Variant:
	return record.get(key,fallback) if record is Dictionary else record.read(key,fallback)
