extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# priest behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	if rules.has(g,id,23):
		damage *= 1.0+minf(1.0,0.1*g.heroes.filter(func(a): return a.hp > 0 and a.summon == "" and a.uid != h.uid and a.blessing_until > g.elapsed).size())
	for k in range(1,4):
		g.pending_hits.append({"at":g.elapsed+k*0.3,"target":target,"damage":damage/3.0,"hero":id,"owner":h.uid})

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var allies = g._allies_near(h.p,float(spec.blessingRadius)).filter(func(a): return a.uid != h.uid)
	if allies.is_empty():
		return false
	for a in allies:
		a.blessing_until = maxf(float(a.blessing_until),g.elapsed+float(spec.blessingDurationSeconds))
		if third and rules.has(g,id,24):
			var base: Dictionary = a.base.duplicate(true)
			base.hp *= 0.15
			base.damage *= 0.5
			base.name = "Spectral "+str(base.name)
			var copy = g._new_actor(base,Vector2(a.p)+Vector2(0.35,0.2))
			copy.summon = "spectral"
			copy.owner = h.uid
			copy.owner_hero = ""
			copy.expires = g.elapsed+5.0
			g.heroes.append(copy)
	return true
