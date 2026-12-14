extends RefCounted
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

static func _beam(g, h, target, delta: float):
	if target.is_empty() or target.hp <= 0 or Vector2(h.p).distance_to(target.p) > float(h.base.range):
		h.beam_target = -1
		h.beam_time = 0.0
		h.beam_clock = 0.0
		return
	if h.beam_target != target.uid:
		h.beam_target = target.uid
		h.beam_time = 0.0
		h.beam_clock = 0.0
	var spec: Dictionary = g.progression.special(g,"necromancer")
	h.beam_time += delta
	h.beam_clock += delta
	var interval = float(spec.beamTickSeconds)
	var ticks = int(floor((float(h.beam_clock)+0.000001)/interval))
	if ticks > 0:
		h.beam_clock -= ticks*interval
		var mult = 1.0+(float(spec.beamMaxRampMultiplier)-1.0)*minf(1.0,float(h.beam_time)/float(spec.beamRampSeconds))
		var count = g.heroes.filter(func(a): return a.hp > 0 and a.summon == "undead" and ActorFields.read_field(a,"owner",-1) == h.uid).size()
		var bonus = minf(0.5,count*0.1) if g.design_rules.has(g,"necromancer",12) else 0.0
		var elite = target.boss or ActorFields.read_field(target,"elite",false)
		if elite and g._owns("R-NEC-B"):
			mult *= 1.25
		if elite and h.beam_time >= float(spec.beamRampSeconds) and g._owns("O-5-NE-A5"):
			mult *= 1.5
		g._damage(target,float(h.base.damage)*float(h.base.speed)*interval*mini(ticks,8)*(mult+bonus),"necromancer",h.uid,"beam")

static func _basic_attack(g, h,target):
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
		for a in g.heroes:
			if a.hp>0 and a.summon=="":
				classes[a.base.id] = true
		if classes.size()>=3:
			bonus += 0.15
	if target.boss or ActorFields.read_field(target,"elite",false):
		bonus += g._sum("eliteBoss",id)+(0.25 if id=="hunter" else 0.0)
	if h.invisible_until>g.elapsed:
		bonus += g._sum("smokeDamage",id)
	damage *= 1.0+bonus
	if h.blessing_until>g.elapsed:
		damage *= 1.0+float(g.progression.special(g,"priest").blessingDamageBonus)
	g.design_rules.basic(g,h,target,damage)
	var rate = float(h.base.speed)
	if h.blessing_until>g.elapsed and g.design_rules.has(g,"priest",12):
		rate *= 1.25 if g.design_rules.has(g,"priest",18) else 1.15
	if id=="druid" and h.bear_until>g.elapsed:
		rate *= 0.8/0.65
	if id=="barbarian" and h.frenzy_until>g.elapsed:
		rate *= float(g.progression.special(g,"barbarian").frenzyAttackSpeedMultiplier)
	if ActorFields.read_field(h,"werewolf",false) or ActorFields.read_field(h,"demon",false):
		rate *= 1.5
	if float(ActorFields.read_field(h,"enlightened_until",0))>g.elapsed:
		rate *= 2.0
	h.cd = 1.0/maxf(0.01,rate)

