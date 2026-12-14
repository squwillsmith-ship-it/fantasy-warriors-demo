extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# knight behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	g._damage(target,damage,id,h.uid)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	if h.p.distance_to(target.p) > 2.3:
		return false
	rules.bash(g,h,spec)
	return true
