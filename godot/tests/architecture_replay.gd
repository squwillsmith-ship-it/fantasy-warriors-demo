extends SceneTree
# Portable replay harness: baseline scene and candidate pure world use identical inputs.
const DT = 1.0/60.0
const CASES = [
	{"name":"early","stage":1,"heroes":3,"enemies":16,"steps":120,"upgraded":false},
	{"name":"all_classes","stage":10,"heroes":15,"enemies":40,"steps":60,"upgraded":true},
	{"name":"crowd","stage":10,"heroes":24,"enemies":96,"steps":30,"upgraded":true},
	{"name":"extended_effects","stage":5,"heroes":15,"enemies":32,"steps":360,"upgraded":true},
	{"name":"extended_crowd","stage":10,"heroes":24,"enemies":96,"steps":180,"upgraded":true}
]
func _initialize():
	call_deferred("_run")
func read_field(record: Variant,key: String,fallback: Variant=null) -> Variant:
	return record.get(key,fallback) if record is Dictionary else record.read(key,fallback)
func f(v: float) -> float:
	return snappedf(v,0.000001)
func signature(g) -> String:
	var actors: Array = []
	for h in g.heroes:
		actors.append([h.uid,h.base.id,h.summon,f(h.hp),f(h.p.x),f(h.p.y),f(h.cd),f(h.charge),f(h.base.damage),read_field(h,"target_uid",-1),read_field(h,"casts",0),read_field(h,"capture",{}).size(),read_field(h,"owner",-1)])
	var foes: Array = []
	for e in g.enemies:
		foes.append([e.uid,f(e.hp),f(e.p.x),f(e.p.y),f(e.cd),e.phase,read_field(e,"last_owner",-1),read_field(e,"last_kind",""),read_field(e,"statuses",[]).size(),read_field(e,"bounty_marks",[]).size()])
	var hits: Array = []
	for hit in g.pending_hits:
		hits.append([f(hit.at),hit.target.uid,f(hit.damage),hit.hero,hit.owner])
	var effects: Array = []
	for e in g.enemies:
		var state: Array = []
		for status in read_field(e,"statuses",[]):
			state.append([status.owner,status.hero,status.kind,f(status.left),f(status.dps)])
		effects.append([e.uid,state,read_field(e,"bleeds",[]),read_field(e,"bounty_marks",[]),read_field(e,"doom_marks",[])])
	var shots: Array = []
	for shot in g.shots:
		shots.append([f(shot.p.x),f(shot.p.y),shot.remaining,shot.hits])
	return JSON.stringify([g.mode,g.rng.state,g.kills,g.earned,g.renown,g.scheduled_kills,g.bounty_earned,f(g.tower_hp),actors,foes,shots,g.totems.size(),hits,effects]).sha256_text()
func fixture(c: Dictionary):
	var g
	if ResourceLoader.exists("res://core/battle_world.gd"):
		g = load("res://core/battle_world.gd").new()
		g.verification_mode = true
		g.simulation_mode = true
		if not g.initialize_catalogue():
			return null
		g.initialize_session()
	else:
		g = load("res://main.tscn").instantiate()
		g.verification_mode = true
		root.add_child(g)
		g.set_physics_process(false)
		g.simulation_mode = true
	g.sandbox = true
	g.stage = c.stage
	g.rng.seed = 246813579
	g.test_spell_nodes = g.progression.nodes.keys() if c.upgraded else []
	g._prepare(false)
	for i in range(c.heroes):
		g.queue.append(g.balance.heroes[i%15].id if c.upgraded else g.balance.heroes[i%3].id)
	g._start_or_continue()
	g.tower_hp = 1000000.0
	for h in g.heroes:
		h.hp = 10000.0
	for i in range(c.enemies):
		var enemy = g._spawn(false,"basic")
		enemy.p = Vector2(g.rng.randf_range(-13.0,13.0),g.rng.randf_range(-8.0,8.0))
		enemy.hp = 1000.0 if c.upgraded else 150.0
		enemy.max_hp = enemy.hp
		enemy.damage = 0.0
	g.spawned = g._wave_slots()
	g.boss_spawned = true
	return g
func _run():
	var report: Array = []
	for c in CASES:
		print("REPLAY_BEGIN ",c.name)
		var timings: Array = []
		var hashes: Array = []
		var samples: Array = []
		for repetition in range(2):
			var g = fixture(c)
			if g==null or g.mode!="battle":
				push_error("Replay setup failed")
				quit(1)
				return
			var trace: Array = [signature(g)]
			var total_us = 0
			for i in range(c.steps):
				var start = Time.get_ticks_usec()
				g._physics_process(DT)
				var duration_us = Time.get_ticks_usec()-start
				total_us += duration_us
				samples.append(duration_us)
				if (i+1)%15==0 or i+1==c.steps:
					trace.append(signature(g))
			timings.append(float(total_us)/1000.0)
			hashes.append(trace)
			if g is Node:
				g.queue_free()
				await process_frame
		if hashes[0]!=hashes[1]:
			push_error("Replay not deterministic: "+c.name)
			quit(1)
			return
		samples.sort()
		var p50 = float(samples[mini(samples.size()-1,ceili(samples.size()*0.5)-1)])/1000.0
		var p95 = float(samples[mini(samples.size()-1,ceili(samples.size()*0.95)-1)])/1000.0
		var p99 = float(samples[mini(samples.size()-1,ceili(samples.size()*0.99)-1)])/1000.0
		var record = {"p50_ms":p50,"p95_ms":p95,"p99_ms":p99,"name":c.name,"steps":c.steps,"heroes":c.heroes,"enemies":c.enemies,"mean_ms":(timings[0]+timings[1])*0.5,"samples_ms":timings,"trace":hashes[0]}
		report.append(record)
		print("REPLAY_CASE "+JSON.stringify(record))
	print("ARCHITECTURE_REPLAY "+JSON.stringify(report))
	quit(0)
