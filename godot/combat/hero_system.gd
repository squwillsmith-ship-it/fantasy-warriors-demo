extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const Necromancer = preload("res://combat/heroes/necromancer.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent hero system. The world owns authoritative state.

static func _hero_special(g, h, delta: float):
	var id: String = h.base.id
	if h.summon != "" or not g.balance.abilities.has(id) or g.balance.abilities[id].trigger != "autoCharge":
		return
	var spec: Dictionary = g.progression.special(g,id)
	var limit = float(spec.get("chargeSeconds",g.balance.combat.specialChargeSeconds))
	h.charge = minf(limit,h.charge+delta*(1.0+g._sum("chargeRate",id)))
	if h.charge < limit:
		return
	var target = g._hero_target(h)
	if target.is_empty() and not id in ["paladin","nun","priest"]:
		return
	if g.design_rules.special(g,h,target,spec):
		h.charge = 0.0
		h.casts = int(ActorFields.read_field(h,"casts",0))+1
		g.last_message = str(h.base.name)+" cast "+str(spec.name)

static func _beam(g,h,target,delta: float):
	Necromancer.beam(g,h,target,delta)

static func _basic_attack(g, h,target):
	var combat: CombatState = g.combat_state
	if target.hp <= 0:
		return
	h.basic_count = int(ActorFields.read_field(h,"basic_count",0))+1
	var id: String = h.base.id
	var damage = float(h.base.damage)
	if h.summon=="spectral":
		# Copies perform simple attacks only; never invoke class effects or credit class kills.
		g._damage(target,damage,"",h.uid,"spectral")
		h.cd = 1.0/maxf(0.01,float(h.base.speed))
		return
	if h.summon=="young_dragon":
		g._damage(target,damage,"dragonkin",int(h.owner),"summon_young_dragon")
		g.early_upgrades.status(g,target,h,"burn",damage*(0.5 if g.design_rules.has(g,"dragonkin",18) else 0.25),4)
		h.cd = 1.0
		return
	if h.summon == "hound" or h.summon == "undead":
		var owner = g.early_upgrades.actor(g,int(h.owner))
		if h.summon == "hound":
			if ActorFields.read_field(h,"whip_boost",false):
				h.whip_boost = false
				damage *= 2.0 if g.design_rules.has(g,"beastmaster",15) else 1.5
			if g.design_rules.has(g,"beastmaster",20) and g.rng.randf()<0.25:
				damage *= 2.0
		var actual = g._damage(target,damage,h.owner_hero,int(h.owner),"summon_"+str(h.summon))
		if h.summon=="hound" and not owner.is_empty() and g.design_rules.has(g,"beastmaster",12):
			g._heal(owner,actual*0.1)
		h.cd = 1.0/maxf(0.01,float(h.base.speed))
		return
	var bonus = 0.0
	if g._owns("R-G06") and h.summon=="":
		var classes: Dictionary = {}
		for a in combat.heroes:
			if a.hp>0 and a.summon=="":
				classes[a.base.id] = true
		if classes.size()>=3:
			bonus += 0.15
	if target.boss or ActorFields.read_field(target,"elite",false):
		bonus += g._sum("eliteBoss",id)+(0.25 if id=="hunter" else 0.0)
	if h.invisible_until>combat.elapsed:
		bonus += g._sum("smokeDamage",id)
	damage *= 1.0+bonus
	if h.blessing_until>combat.elapsed:
		damage *= 1.0+float(g.progression.special(g,"priest").blessingDamageBonus)
	g.design_rules.basic(g,h,target,damage)
	h.cd = _attack_cycle(g,h)

static func _attack_cycle(g,h) -> float:
	var id: String = h.base.id
	var combat: CombatState = g.combat_state
	var rate = float(h.base.speed)
	if h.blessing_until>combat.elapsed and g.design_rules.has(g,"priest",12):
		rate *= 1.25 if g.design_rules.has(g,"priest",18) else 1.15
	if id=="druid" and h.bear_until>combat.elapsed:
		rate *= 0.8/0.65
	if id=="barbarian" and h.frenzy_until>combat.elapsed:
		rate *= float(g.progression.special(g,"barbarian").frenzyAttackSpeedMultiplier)
	if ActorFields.read_field(h,"werewolf",false) or ActorFields.read_field(h,"demon",false):
		rate *= 1.5
	if float(ActorFields.read_field(h,"enlightened_until",0))>combat.elapsed:
		rate *= 2.0
	return 1.0/maxf(0.01,rate)

