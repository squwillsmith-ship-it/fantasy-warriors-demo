extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# hunter behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	if rules.marked(g,target,h.uid):
		damage *= 1.0+(0.25 if rules.has(g,id,12) else 0.0)+(0.5 if rules.has(g,id,20) and target.hp < float(target.max_hp)*0.25 else 0.0)
	g._damage(target,damage,id,h.uid)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var current = g._hero_target(h)
	if current.is_empty():
		return false
	rules.mark(g,h,current,spec)
	return true
