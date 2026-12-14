extends SceneTree
# Scripted lifecycle equivalence, not an organic balance simulation.
# Both versions receive the same seed, real ticks, and explicit test-controlled outcomes.
const SEED = 813579
const DT = 1.0/60.0
const STOPS = [1,3,5,7,9,10]
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)
func snapshot(g) -> String:
	var data = [g.mode,g.stage,g.prestige,g.run_highest,g.campaign_complete,g.renown,g.shards,g.coins,g.run_kills,g.run_clears,g.owned,g.legacy_owned,g.gateways,g.class_kills,g.attempted_stages,g.pity_ledger,g.pack_opens,g.discovered_heroes,g.owned_skins,g.pending_bounty,g.black_pending,g.endless_wave,g.endless_best,g.endless_last,g.merchant_rules.stock,g.black_market.snapshot(),g.rng.state]
	return JSON.stringify(data).sha256_text()
func fixture():
	var g = load("res://core/battle_world.gd").new()
	g.verification_mode = true
	g.simulation_mode = true
	g.initialize_catalogue()
	g.rng.seed = SEED
	g.initialize_session()
	return g
func prepare_upgrade(g,legacy: bool):
	for id in g.progression.nodes:
		if id.begins_with("R-")==legacy and g.progression.check(g,id)=="":
			g._purchase(id)
			return
func attempt(g,won: bool):
	if g.black_market.active:
		g._black_preview_pressed()
	g._buy_offer(0)
	check(not g.queue.is_empty(),"Affordable deployment")
	g._start_or_continue()
	check(g.mode=="battle","Attempt enters battle")
	# Real early combat, then a scripted result independent of balance.
	for i in range(90):
		g._physics_process(DT)
	if g.mode=="battle":
		if won:
			g.scheduled_kills = g._wave_slots()
		g._finish(won)
	check(g.mode==("won" if won else "lost"),"Expected scripted outcome")
	g._start_or_continue()
func boss_trace(stage: int) -> String:
	var g = fixture()
	g._toggle_test(true)
	g.stage = stage
	g.test_prestige = 5
	g._prepare(false)
	for id in ["knight","mage","priest","necromancer"]:
		g._queue_test(id)
	g._start_or_continue()
	g.tower_hp = 1000000.0
	for h in g.heroes:
		h.hp = 100000.0
	g.spawned = g._wave_slots()
	var boss = g._spawn(true)
	g.boss_spawned = true
	var trace: Array = []
	# Exercise signature timer and boss phase/death handling with fixed input.
	for i in range(180):
		g._physics_process(DT)
		if (i+1)%30==0:
			var actors: Array = []
			for h in g.heroes:
				actors.append([h.uid,h.base.id,snappedf(h.hp,0.000001),snappedf(h.p.x,0.000001),snappedf(h.p.y,0.000001)])
			var enemies: Array = []
			for e in g.enemies:
				enemies.append([e.uid,e.kind,e.phase,snappedf(e.hp,0.000001),snappedf(e.p.x,0.000001),snappedf(e.p.y,0.000001)])
			trace.append([g.mode,g.rng.state,actors,enemies,g.kills,g.earned])
	for i in range(8):
		if g.enemies.is_empty():
			break
		for e in g.enemies:
			e.hp = 0.0
		g._resolve_deaths()
		trace.append([g.enemies.size(),g.kills,g.earned,boss.phase])
	if g.mode=="battle":
		g._physics_process(DT)
	trace.append([g.mode,g.kills,g.earned])
	check(g.mode=="won","Boss "+str(stage)+" resolves")
	return JSON.stringify(trace).sha256_text()
func _run():
	var g = fixture()
	var trace: Array = []
	var clears = 0
	for cycle in range(STOPS.size()):
		prepare_upgrade(g,true)
		attempt(g,false)
		trace.append(snapshot(g))
		for stage in range(1,STOPS[cycle]+1):
			check(g.stage==stage,"Campaign stage progression")
			prepare_upgrade(g,false)
			for tier in range(1,5):
				if g.progression.can_gateway(g,tier):
					g._open_gateway(tier)
			attempt(g,true)
			clears+=1
			trace.append(snapshot(g))
		if cycle<STOPS.size()-1:
			g._prestige_now()
			check(g.prestige==cycle+1 and g.stage==1,"Prestige reset")
			trace.append(snapshot(g))
	check(g.campaign_complete and g.prestige==5,"All ten stages reached with five scripted prestiges")
	g._toggle_endless()
	check(g.endless_wave==1,"Endless entry")
	for i in range(5):
		attempt(g,true)
		trace.append(snapshot(g))
	check(g.endless_best==5 and g.endless_wave==6,"Endless continuation")
	attempt(g,false)
	check(g.endless_wave==0 and g.stage==10,"Endless defeat")
	trace.append(snapshot(g))
	var bosses: Array = []
	for stage in range(1,11):
		bosses.append(boss_trace(stage))
	if failures.is_empty():
		print("CAMPAIGN_EQUIVALENCE "+JSON.stringify({"clears":clears,"prestiges":5,"bosses":bosses,"trace":trace}))
		quit(0)
	else:
		print("Campaign equivalence failures: ",failures)
		quit(1)
