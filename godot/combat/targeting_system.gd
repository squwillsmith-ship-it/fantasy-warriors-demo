extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
const HeroState = preload("res://core/entities/hero_state.gd")
const EnemyState = preload("res://core/entities/enemy_state.gd")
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
	var combat: CombatState = g.combat_state
	var result: Array = []
	for candidate in (combat.enemy_index.radius_reuse(origin,radius) if combat.enemy_index_active else combat.enemies):
		var e: EnemyState = candidate
		if e.hp > 0 and origin.distance_to(e.p) <= radius:
			result.append(e)
	result.sort_custom(func(a,b): return origin.distance_squared_to(a.p) < origin.distance_squared_to(b.p))
	return result

static func _allies_near(g, origin: Vector2, radius: float) -> Array:
	var combat: CombatState = g.combat_state
	return combat.heroes.filter(func(h): return h.hp > 0 and h.summon == "" and origin.distance_to(h.p) <= radius)

static func _enemy_target(g, origin: Vector2):
	var combat: CombatState = g.combat_state
	var best = {}
	var distance = float(g.balance.combat.enemyHeroDetection)
	var candidates = combat.hero_index.radius_reuse(origin,distance) if combat.hero_index_active else combat.heroes
	var now: float = combat.elapsed
	for candidate in candidates:
		var h: HeroState = candidate
		if h.hp<=0 or h.invisible_until>now:
			continue
		var d = origin.distance_to(h.p)
		if d<distance:
			distance = d
			best = h
	return best

static func _enemy_moved(g, e):
	var combat: CombatState = g.combat_state
	if combat.enemy_index_active:
		combat.enemy_index.moved(e)

static func _totem_target(g, origin: Vector2) -> Dictionary:
	var combat: CombatState = g.combat_state
	if combat.totems.is_empty():
		return {}
	var best = {}
	var distance = INF
	for t in combat.totems:
		var d = origin.distance_to(t.p)
		if t.hp > 0 and float(t.expires) > combat.elapsed and d <= float(t.radius) and d < distance:
			best = t
			distance = d
	return best

static func _hero_target(g, h):
	var combat: CombatState = g.combat_state
	# A living target stays committed until death; do not abandon it just because another is nearer.
	var committed: int = h.target_uid
	if combat.enemy_index_active:
		var target = combat.enemy_index.lookup(committed)
		if not target.is_empty() and target.hp>0:
			return target
	else:
		var target = g._enemy_by_uid(committed)
		if not target.is_empty() and target.hp > 0:
			return target
	var best = {}
	var distance: float = g.FIELD.size.length()/g.SCALE/2.0
	var limit: float = distance
	var lure: Variant = {}
	var lure_distance: float = 3.0
	var now: float = combat.elapsed
	var origin: Vector2 = h.p
	for candidate in (combat.enemy_index.radius_reuse(origin,limit) if combat.enemy_index_active else combat.enemies):
		var e: EnemyState = candidate
		if e.hp <= 0 or (e.ethereal and e.vulnerable_until <= now):
			continue
		var d = origin.distance_to(e.p)
		if d<=limit and (e.kind=="decoy" or (e.stage==8 and e.elite)) and d<=lure_distance:
			lure = e
			lure_distance = d
		if d < distance:
			best = e
			distance = d
	if not lure.is_empty():
		best = lure
	h.target_uid = int(ActorFields.read_field(best,"uid",-1))
	return best

static func _summon_target(g, h):
	var combat: CombatState = g.combat_state
	var best = {}
	var score = INF
	var committed = g._enemy_by_uid(h.target_uid)
	if not committed.is_empty() and committed.hp>0:
		return committed
	var limit = g.FIELD.size.length()/g.SCALE/2.0
	var now: float = combat.elapsed
	var origin: Vector2 = h.p
	var hound: bool = h.summon == "hound"
	for candidate in (combat.enemy_index.radius_reuse(origin,limit) if combat.enemy_index_active else combat.enemies):
		var e: EnemyState = candidate
		if e.hp <= 0 or (e.ethereal and e.vulnerable_until<=now):
			continue
		var distance = origin.distance_to(e.p)
		var rank = distance
		if hound and e.beast_focus > now:
			rank *= 0.35
		if distance <= limit and rank < score:
			score = rank
			best = e
	h.target_uid = int(ActorFields.read_field(best,"uid",-1))
	return best

static func _slow_at(g, p: Vector2) -> float:
	var combat: CombatState = g.combat_state
	var mult = 1.0
	for trap in combat.traps:
		if float(trap.until) > combat.elapsed and p.distance_to(trap.p) <= float(trap.radius):
			mult = minf(mult,float(trap.slow))
	return minf(mult,g.actions.slow(g,p))

