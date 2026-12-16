extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
const TimedStatus = preload("res://core/entities/timed_status.gd")
# Shared current-design combat primitives; no retired class upgrade logic.

func charge(g,h,fraction: float):
	if h.hp > 0 and g.balance.abilities.has(h.base.id):
		var spec: Dictionary = g.balance.abilities[h.base.id]
		if spec.trigger == "autoCharge":
			var limit = float(spec.get("chargeSeconds",g.balance.combat.specialChargeSeconds))
			h.charge = minf(limit,float(h.charge)+limit*fraction)

func cooldown(g,h,key: String,seconds: float) -> bool:
	var combat: CombatState = g.combat_state
	if combat.elapsed-float(ActorFields.read_field(h,key,-INF)) < seconds:
		return false
	h[key] = combat.elapsed
	return true

func own(e,h,kind: String) -> Array:
	return ActorFields.read_field(e,"statuses",[]).filter(func(s): return s.owner == h.uid and s.kind == kind and s.left > 0)

func status(g,e,h,kind: String,total: float,duration: float,cap: int = 1):
	var combat: CombatState = g.combat_state
	if e.hp <= 0 or total <= 0:
		return
	var list: Array = ActorFields.read_field(e,"statuses",[])
	var matches = own(e,h,kind)
	if matches.size() >= cap:
		matches.sort_custom(func(a,b): return a.left < b.left)
		list.erase(matches[0])
	list.append(TimedStatus.new(h.uid,h.base.id,kind,duration,total/duration))
	e.statuses = list
	combat.effect_registry.refresh(e)

func burning(e) -> bool:
	return ActorFields.read_field(e,"statuses",[]).any(func(s): return s.kind == "burn" and s.left > 0)

func actor(g,uid: int):
	var h = g._hero_by_uid(uid)
	return h if not h.is_empty() and h.hp > 0 else {}

func shield(g,h,amount: float,duration: float):
	var combat: CombatState = g.combat_state
	if h.hp > 0 and (float(h.shield_until) <= combat.elapsed or amount >= float(h.shield)):
		h.shield = amount
		h.shield_until = combat.elapsed+duration
		h.aegis_owner = -1
		h.bash_shield = false

func tick(g,delta: float):
	var combat: CombatState = g.combat_state
	for e in g._status_targets():
		var statuses: Array = e.statuses
		if statuses.is_empty():
			combat.effect_registry.refresh(e)
			continue
		for s in statuses:
			if e.hp <= 0:
				break
			var active = minf(delta,float(s.left))
			s.left -= active
			var actual = g._damage(e,float(s.dps)*active,s.hero,int(s.owner),s.kind)
			if s.kind=="burn" and s.hero=="dragonkin" and g.design_rules.has(g,"dragonkin",20):
				var dragon = actor(g,s.owner)
				if not dragon.is_empty():
					g._heal(dragon,actual*0.1)
			if s.kind=="poison" and g.design_rules.has(g,"rogue",23):
				var owner = actor(g,s.owner)
				if not owner.is_empty():
					g._heal(owner,actual*0.1)
		e.statuses = statuses.filter(func(s): return s.left > 0.000001)
		combat.effect_registry.refresh(e)
