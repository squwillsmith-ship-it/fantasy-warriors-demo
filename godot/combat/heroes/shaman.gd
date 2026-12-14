extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# shaman behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var radius = 1.15*(1.0+0.25*rules.count(g,id,[6,17]))
	var targets = [target]+g._nearby(target.p,radius).filter(func(e): return e != target).slice(0,4)
	for e in targets:
		e.weak_until = g.elapsed+3.0
		e.weak_amount = 0.15+0.05*rules.count(g,id,[7,14])
		var amount = damage*(1.0 if e == target else 0.6)
		if rules.has(g,id,12):
			g.early_upgrades.status(g,e,h,"corrosion",amount*0.3*(1.0+0.25*rules.count(g,id,[13,21])),4)
		g._damage(e,amount,id,h.uid)
		if rules.has(g,id,23) and h.basic_count%4 == 0:
			for i in range(2):
				g._damage(e,amount*0.5,id,h.uid,"derived")
	if rules.has(g,id,16) and h.basic_count%4 == 0:
		for t in g.totems:
			if t.owner == h.uid and t.hp > 0:
				t.hp = minf(float(t.max_hp),float(t.hp)+float(t.max_hp)*0.2)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	g.totems = g.totems.filter(func(t): return t.owner != h.uid)
	var giant = third and rules.has(g,id,24)
	var hp = float(spec.totemHealth)*(2.0 if giant else 1.0)
	g.totems.append({"p":Vector2(h.p)+Vector2(-0.3,0),"hp":hp,"max_hp":hp,"owner":h.uid,"expires":g.elapsed+float(spec.totemLifetimeSeconds),"radius":float(spec.totemAggroRadius)*(1.5 if giant else 1.0),"giant":giant,"pulse":g.elapsed+2.0})
	return true
