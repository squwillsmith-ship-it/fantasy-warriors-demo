extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# paladin behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	g._damage(target,damage,id,h.uid)
	g.hazards.append({"p":target.p,"left":2.0,"clock":0.0,"radius":1.1*(1.0+0.25*rules.count(g,id,[7,22])),"dps":float(h.base.damage)*0.15*(1.0+0.25*rules.count(g,id,[6,14]))*(2.0 if ActorFields.read_field(h,"next_patch",false) else 1.0),"hero":id,"owner":h.uid})
	h.next_patch = false

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var global_cast = third and rules.has(g,id,24)
	var allies = g.heroes.filter(func(a): return a.hp>0 and a.summon=="" and (global_cast or (a.uid != h.uid and Vector2(a.p).distance_to(h.p)<=float(spec.shieldRadius))))
	if allies.is_empty():
		return false
	for a in allies:
		var amount = float(a.base.hp)*0.2*(1.0+0.25*rules.count(g,id,[8,13,21]))
		if a.shield_until <= g.elapsed or amount >= float(a.shield):
			a.shield = amount
			a.shield_until = g.elapsed+float(spec.shieldDurationSeconds)
			a.aegis_owner = h.uid
			a.bash_shield = false
		if rules.has(g,id,12):
			g._heal(a,float(a.base.hp)*0.075)
	if rules.has(g,id,16):
		h.next_patch = true
	return true
