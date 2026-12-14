extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# barbarian behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var frenzy = h.frenzy_until > g.elapsed
	if rules.has(g,id,20) and h.hp < float(h.base.hp)*0.25:
		damage *= 1.5
	if rules.has(g,id,23) and h.basic_count%3 == 0:
		damage *= 2.0
	var radius = 1.3*(1.0+0.25*rules.count(g,id,[6,14]))
	var full = frenzy and rules.has(g,id,24)
	var cap = 12 if full else 4+rules.count(g,id,[7,18])
	var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
	var actual = g._damage(target,damage,id,h.uid)
	var hit = 1
	for e in g._nearby(h.p,radius):
		if hit >= cap:
			break
		if e != target and (full or direction.dot((Vector2(e.p)-Vector2(h.p)).normalized()) >= cos(deg_to_rad(50))):
			actual += g._damage(e,damage*0.7,id,h.uid)
			hit += 1
	var life = 0.15 if rules.has(g,id,22) else (0.1 if rules.has(g,id,13) else (0.05 if rules.has(g,id,8) else 0.0))
	g._heal(h,actual*life)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	h.frenzy_until = g.elapsed+float(spec.frenzyDurationSeconds)
	h.frenzy_extra = 0.0
	return true
