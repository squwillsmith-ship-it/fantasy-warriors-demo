extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# nun behavior. Shared status and progression rules stay in the engine.

static func basic(rules,g,h,target,damage: float):
	var id = str(h.base.id)
	h.combo = (int(h.combo)+1)%3
	g._damage(target,damage*(3.0 if rules.has(g,id,19) else (2.0 if rules.has(g,id,11) else 1.0)) if h.combo == 0 else damage,id,h.uid)
	if h.combo == 0:
		if not target.boss and int(ActorFields.read_field(target,"capturing",0)) == 0:
			var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE*0.8
			target.p = (Vector2(target.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*0.45).clamp(-half,half)
			g._enemy_moved(target)
		if rules.has(g,id,12):
			g.early_upgrades.charge(g,h,0.15 if rules.has(g,id,22) else 0.10)
		if rules.has(g,id,16):
			var allies = g.heroes.filter(func(a): return a.hp > 0 and a.summon == "" and a.uid != h.uid and a.hp < a.base.hp)
			allies.sort_custom(func(a,b): return a.hp/a.base.hp < b.hp/b.base.hp)
			if not allies.is_empty():
				g._heal(allies[0],float(allies[0].base.hp)*0.05)

static func special(rules,g,h,target,spec: Dictionary,third: bool) -> bool:
	var id = str(h.base.id)
	if ActorFields.read_field(h,"enlightened_until",0.0)>g.elapsed:
		return false
	if not g._allies_near(h.p,float(spec.sanctuaryRadius)).any(func(a): return a.hp<float(a.base.hp)-0.001):
		return false
	h.sanctuary_until = g.elapsed+float(spec.sanctuaryLifetimeSeconds)
	h.sanctuary_tick = 0.0
	h.sanctuary_active = true
	if third and rules.has(g,id,24):
		h.enlightened_until = h.sanctuary_until
	return true
