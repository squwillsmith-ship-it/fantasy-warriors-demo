extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# mage behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var meteor = rules.has(g,id,24) and h.basic_count%5 == 0
	var radius = 1.3*(1.0+0.25*rules.count(g,id,[6,17]))*(2.0 if meteor else 1.0)
	var primary = damage*(1.25 if rules.has(g,id,16) and g.early_upgrades.burning(target) else 1.0)*(2.0 if meteor else 1.0)
	var splash = float(h.base.damage)*(0.6+0.15*rules.count(g,id,[7,21]))*(2.0 if meteor else 1.0)
	var nearby = g._nearby(target.p,radius).filter(func(e): return e != target)
	if rules.has(g,id,8):
		g.early_upgrades.status(g,target,h,"burn",primary*(0.35 if rules.has(g,id,9) else 0.25),3)
	g._damage(target,primary,id,h.uid)
	for e in nearby.slice(0,4):
		if rules.has(g,id,8):
			g.early_upgrades.status(g,e,h,"burn",splash*(0.35 if rules.has(g,id,9) else 0.25),3)
		g._damage(e,splash,id,h.uid,"derived")

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	rules.chain(g,h,target,spec,1)
	if third and rules.has(g,id,23):
		var next = target if target.hp > 0 else g._nearest(target.p,g.enemies,float(spec.chainJumpRange))
		if not next.is_empty():
			rules.chain(g,h,next,spec,0.5)
	return true
