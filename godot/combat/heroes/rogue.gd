extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# rogue behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var stacks = g.early_upgrades.own(target,h,"poison")
	var cap = 6+2*rules.count(g,id,[8,14,18])
	if rules.has(g,id,16) and stacks.size() >= cap:
		var total = 0.0
		for s in stacks:
			total += float(s.dps)*float(s.left)
			target.statuses.erase(s)
		g._damage(target,total*(2.0 if rules.has(g,id,21) else 1.5),id,h.uid,"derived")
	g._damage(target,damage,id,h.uid)
	for i in range(2 if rules.has(g,id,20) and h.invisible_until > g.elapsed else 1):
		rules.poison(g,h,target)
	h.combo = (int(h.combo)+1)%2

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	h.invisible_until = g.elapsed+float(spec.invisibilityDurationSeconds)
	if rules.has(g,id,24):
		rules.clouds.append({"p":h.p,"owner":h.uid,"expires":h.invisible_until,"next":g.elapsed+1.0})
	return true
