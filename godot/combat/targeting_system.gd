extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent targeting system. The world owns authoritative state.

static func _nearest(g, origin: Vector2, group: Array, limit: float):
	var best = {}
	var distance = limit
	for item in group:
		if item.hp <= 0:
			continue
		var d = origin.distance_to(item.p)
		if d < distance:
			distance = d
			best = item
	return best

static func _nearby(g, origin: Vector2, radius: float) -> Array:
	var result: Array = []
	for e in (g.enemy_index.radius_reuse(origin,radius) if g.enemy_index_active else g.enemies):
		if e.hp > 0 and origin.distance_to(e.p) <= radius:
			result.append(e)
	result.sort_custom(func(a,b): return origin.distance_squared_to(a.p) < origin.distance_squared_to(b.p))
	return result

static func _allies_near(g, origin: Vector2, radius: float) -> Array:
	return g.heroes.filter(func(h): return h.hp > 0 and h.summon == "" and origin.distance_to(h.p) <= radius)

static func _enemy_target(g, origin: Vector2):
	var best = {}
	var distance = float(g.balance.combat.enemyHeroDetection)
	var candidates = g.hero_index.radius_reuse(origin,distance) if g.hero_index_active else g.heroes
	for h in candidates:
		if h.hp<=0 or float(h.invisible_until)>g.elapsed:
			continue
		var d = origin.distance_to(h.p)
		if d<distance:
			distance = d
			best = h
	return best

static func _enemy_moved(g, e):
	if g.enemy_index_active:
		g.enemy_index.moved(e)

static func _totem_target(g, origin: Vector2) -> Dictionary:
	var best = {}
	var distance = INF
	for t in g.totems:
		var d = origin.distance_to(t.p)
		if t.hp > 0 and float(t.expires) > g.elapsed and d <= float(t.radius) and d < distance:
			best = t
			distance = d
	return best

static func _hero_target(g, h):
	# A living target stays committed until death; do not abandon it just because another is nearer.
	var committed = int(ActorFields.read_field(h,"target_uid",-1))
	if g.enemy_index_active:
		var target = g.enemy_index.lookup(committed)
		if not target.is_empty() and target.hp>0:
			return target
	else:
		var target = g._enemy_by_uid(committed)
		if not target.is_empty() and target.hp > 0:
			return target
	var best = {}
	var distance = float(g.balance.combat.acquisitionRange)
	for e in (g.enemy_index.radius_reuse(h.p,distance) if g.enemy_index_active else g.enemies):
		if e.hp <= 0 or (e.ethereal and e.vulnerable_until <= g.elapsed):
			continue
		var d = Vector2(h.p).distance_to(e.p)
		if d < distance:
			best = e
			distance = d
	h.target_uid = int(ActorFields.read_field(best,"uid",-1))
	return best

static func _summon_target(g, h):
	var best = {}
	var score = INF
	var limit = g.FIELD.size.length()/g.SCALE/2.0
	for e in (g.enemy_index.radius_reuse(h.p,limit) if g.enemy_index_active else g.enemies):
		if e.hp <= 0:
			continue
		var distance = Vector2(h.p).distance_to(e.p)
		var rank = distance
		if h.summon == "hound" and float(ActorFields.read_field(e,"beast_focus",0.0)) > g.elapsed:
			rank *= 0.35
		if distance <= limit and rank < score:
			score = rank
			best = e
	return best

static func _slow_at(g, p: Vector2) -> float:
	var mult = 1.0
	for trap in g.traps:
		if float(trap.until) > g.elapsed and p.distance_to(trap.p) <= float(trap.radius):
			mult = minf(mult,float(trap.slow))
	return minf(mult,g.actions.slow(g,p))

