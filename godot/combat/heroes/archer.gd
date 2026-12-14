extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# archer behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var critical = rules.crit(g)
	var amount = damage*(2.5 if rules.has(g,id,22) else 2.0) if critical else damage
	var actual = g._damage(target,amount,id,h.uid)
	if critical and actual>0.0 and not g.simulation_mode and g.visual_event.has_connections():
		g.visual_event.emit("critical",target.p,{"hero":id,"amount":actual})
	if critical and rules.has(g,id,16):
		g.early_upgrades.charge(g,h,0.1)
	if rules.has(g,id,20):
		var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
		var end = Vector2(h.p)+direction*float(h.base.range)
		var hits = g.enemies.filter(func(e): return e != target and e.hp > 0 and (Vector2(e.p)-Vector2(target.p)).dot(direction)>0 and Geometry2D.get_closest_point_to_segment(e.p,target.p,end).distance_to(e.p)<0.35)
		hits.sort_custom(func(a,b): return Vector2(target.p).distance_squared_to(a.p)<Vector2(target.p).distance_squared_to(b.p))
		if not hits.is_empty():
			g._damage(hits[0],amount*0.5,id,h.uid,"derived")

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var number = int(spec.volleyArrowCount)*(2 if third and rules.has(g,id,24) else 1)
	for e in g._nearby(target.p,float(spec.volleyRadius)).slice(0,number):
		var amount = float(spec.volleyDamage)*( (2.5 if rules.has(g,id,22) else 2.0) if rules.has(g,id,23) and rules.crit(g) else 1.0)
		g._damage(e,amount,id,h.uid)
		if rules.has(g,id,12):
			g.early_upgrades.status(g,e,h,"volley_bleed",amount*(0.5 if rules.has(g,id,18) else 0.25),3)
	return true
