extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# warlock behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	var marks: Array = ActorFields.read_field(target,"doom_marks",[]).filter(func(m): return m.owner != h.uid and float(m.until)>g.elapsed)
	marks.append(rules.doom_mark(g,h,false))
	target.doom_marks = marks
	g._damage(target,damage*(1.0+float(ActorFields.read_field(h,"doom_bonus",0))),id,h.uid)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var own = ActorFields.read_field(target,"doom_marks",[]).any(func(m): return m.owner==h.uid and m.until>g.elapsed)
	var actual = g._damage(target,float(spec.siphonDamage)*(2.0 if own and rules.has(g,id,16) else 1.0)*(1.5 if ActorFields.read_field(h,"demon",false) else 1.0),id,h.uid,"siphon")
	var healing = actual*0.5
	var healed = g._heal(h,healing)
	if rules.has(g,id,11) and healing>healed:
		g.early_upgrades.shield(g,h,minf(float(h.base.hp)*(0.6 if rules.has(g,id,17) else 0.3),float(h.shield)+healing-healed),5)
	return true
