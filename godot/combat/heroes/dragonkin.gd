extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# dragonkin behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	g._damage(target,damage,id,h.uid)
	var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
	var dest = Vector2(h.p)+direction*0.32
	if dest.length() > 1.2:
		h.p = dest
	if not target.boss and int(ActorFields.read_field(target,"capturing",0)) == 0:
		var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE*0.8
		target.p = (Vector2(target.p)+direction*0.6).clamp(-half,half)
		g._enemy_moved(target)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
	var number = 0
	for e in g._nearby(h.p,float(spec.breathRange)):
		if number>=int(spec.breathTargets):
			break
		if direction.dot((Vector2(e.p)-Vector2(h.p)).normalized())>=cos(deg_to_rad(float(spec.breathConeDegrees)*0.5)):
			var amount = float(spec.breathDamage)*(2.0 if third and rules.has(g,id,22) else 1.0)
			g._damage(e,amount,id,h.uid)
			if rules.has(g,id,11):
				g.early_upgrades.status(g,e,h,"burn",amount*(0.5 if rules.has(g,id,18) else 0.25),4)
			if rules.has(g,id,23):
				g.hazards.append({"p":e.p,"left":5.0,"clock":0.0,"radius":0.8,"dps":float(spec.breathDamage)*0.1,"hero":id,"owner":h.uid})
			number += 1
	if number==0:
		return false
	return true
