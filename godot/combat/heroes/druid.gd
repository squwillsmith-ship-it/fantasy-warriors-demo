extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# druid behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	if h.bear_until > g.elapsed:
		var actual = g._damage(target,damage*(1.0+g._sum("bearDamage",id)+(minf(1.0,int(ActorFields.read_field(h,"bear_kills",0))*0.1) if rules.has(g,id,20) else 0.0)),id,h.uid)
		g._heal(h,actual*(0.25 if rules.has(g,id,15) else (0.15 if rules.has(g,id,11) else 0.0)))
	else:
		var end = Vector2(h.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*float(h.base.range)
		var width = 0.45*(1.0+0.25*rules.count(g,id,[6,21]))
		var nearby = g.enemies.filter(func(e): return e != target and e.hp > 0 and Geometry2D.get_closest_point_to_segment(e.p,h.p,end).distance_to(e.p)<width)
		nearby.sort_custom(func(a,b): return Vector2(h.p).distance_squared_to(a.p)<Vector2(h.p).distance_squared_to(b.p))
		for e in [target]+nearby.slice(0,3+rules.count(g,id,[5,14])):
			var amount = damage*(1.0 if e == target else 0.7)
			if rules.has(g,id,10):
				g.early_upgrades.status(g,e,h,"thorns",amount*(0.5 if rules.has(g,id,22) else 0.25),4)
			g._damage(e,amount,id,h.uid)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	rules.enter_bear(g,h,spec)
	return true
