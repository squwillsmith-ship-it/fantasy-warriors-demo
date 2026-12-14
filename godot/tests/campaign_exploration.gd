extends SceneTree
const ActorFields = preload("res://core/entities/actor_state.gd")
# Exploratory native campaign simulation: no artificial kills, currency, stage skips or prestige grants.
# Fixed 30 Hz, auto-target tower, auto-rescue, a deterministic affordable-purchase policy.
const SEEDS = [1729,2718,31415]
const ATTEMPTS = 60
const DT = 1.0/30.0
const LIMIT = 240.0
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)
func upgrades(g):
	var bought = 0
	for i in range(3):
		var best = ""
		var best_score = -INF
		for id in g.progression.nodes:
			if id.begins_with("R-") or g.progression.check(g,id)!="":
				continue
			var n = g.progression.nodes[id]
			var score = 0.0
			if id.begins_with("D-T"):
				score = 100.0
			elif id.begins_with("O-TW"):
				score = 75.0
			elif n.get("hero","")!="":
				score = 55.0+float(g.class_kills.get(n.hero,0))*0.2
			else:
				score = 35.0
			score -= float(g.progression.cost(g,id))*0.1
			if score>best_score:
				best_score = score
				best = id
		if best=="":
			break
		g._purchase(best)
		bought += 1
	for t in range(1,5):
		if g.progression.can_gateway(g,t):
			g._open_gateway(t)
	return bought
func legacy_upgrades(g):
	for i in range(3):
		var best = ""
		var best_score = -INF
		for id in g.progression.nodes:
			if not id.begins_with("R-") or g.progression.check(g,id)!="":
				continue
			var score = (100.0 if id.begins_with("R-E") else (80.0 if id.begins_with("R-G") else 60.0))-float(g.progression.cost(g,id))*5.0
			if score>best_score:
				best_score = score
				best = id
		if best=="":
			break
		g._purchase(best)
func buy_stock(g):
	if g.black_market.active:
		g._black_preview_pressed()
	while true:
		var best = -1
		var value = -INF
		for i in range(g.merchant_rules.stock.offers.size()):
			var o = g.merchant_rules.stock.offers[i]
			var price = g.merchant_rules.price(o)
			if o.sold or price>g.coins:
				continue
			var score = float(o.qty)/maxf(1.0,float(price))+float(o.pack)*0.08
			if score>value:
				best = i
				value = score
		if best<0:
			break
		g._buy_offer(best)
func fight(g):
	g._start_or_continue()
	# Mimic a player who aims toward the nearest enemy and taps rescues at 8 taps/sec.
	var steps = 0
	while g.mode=="battle" and g.elapsed<LIMIT:
		if steps%6==0:
			var nearest = g._nearest(Vector2.ZERO,g.enemies,100.0)
			if not nearest.is_empty() and Vector2(nearest.p).length()>0.01:
				g.aim = Vector2(nearest.p).normalized()
		if steps%4==0:
			for h in g.heroes:
				if not ActorFields.read_field(h,"capture",{}).is_empty():
					g.actions.press(g,h)
		g._physics_process(DT)
		steps += 1
	return g.mode
func _run():
	var report: Array = []
	for seed in SEEDS:
		var g = load("res://main.tscn").instantiate()
		g.verification_mode = true
		root.add_child(g)
		g.set_physics_process(false)
		g.simulation_mode = true
		g.rng.seed = seed
		g._prepare(false)
		var rows: Array = []
		var stall = 0
		var highest_lifetime = 0
		var first_clear = 0
		for attempt in range(1,ATTEMPTS+1):
			if g.run_highest>0 and g.prestige<5 and (stall>=5 or g.run_highest>=mini(9,3+g.prestige)):
				g._prestige_now()
				stall=0
			legacy_upgrades(g)
			var spent = upgrades(g)
			var before = g.renown
			var stage = g.stage
			buy_stock(g)
			check(not g.queue.is_empty(),"Affordable stock seed %d attempt %d"%[seed,attempt])
			if g.queue.is_empty():
				break
			var outcome = fight(g)
			var timed_out = outcome=="battle"
			if timed_out:
				g._abandon()
			var row = {"attempt":attempt,"stage":stage,"prestige":g.prestige,"outcome":"timeout" if timed_out else outcome,"seconds":snappedf(g.elapsed,0.1),"kills":g.scheduled_kills,"renown_earned":g.renown-before,"upgrades":spent,"tower_hp":snappedf(g.tower_hp,0.1)}
			rows.append(row)
			if outcome=="won":
				highest_lifetime=maxi(highest_lifetime,stage)
				stall=0
				if first_clear==0:
					first_clear=attempt
			else:
				stall+=1
			if not timed_out:
				check(g.renown>before,"Resolved attempt earns Renown")
			check(g.coins>=0 and g.renown>=0,"Nonnegative economy")
			if g.campaign_complete:
				break
			g._start_or_continue()
			await process_frame
		report.append({"seed":seed,"highest_stage":highest_lifetime,"first_clear_attempt":first_clear,"prestiges":g.prestige,"renown":g.renown,"owned":g.owned.size(),"legacy_owned":g.legacy_owned.size(),"attempts":rows})
		g.queue_free()
		await process_frame
	print("CAMPAIGN_REPORT "+JSON.stringify(report))
	if failures.is_empty():
		print("Native campaign exploration passed")
		quit(0)
	else:
		quit(1)
