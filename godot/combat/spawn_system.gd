extends RefCounted
# Scene-independent spawn system. The world owns authoritative state.

static func _new_actor(g, base: Dictionary, p: Vector2) -> Dictionary:
	var actor = {"base":base,"p":p,"hp":float(base.hp),"cd":0.0,"charge":0.0,"uid":g.next_uid,"combo":0,"shield":0.0,"shield_until":0.0,"frenzy_until":0.0,"invisible_until":0.0,"blessing_until":0.0,"sanctuary_until":0.0,"sanctuary_tick":0.0,"bear_until":0.0,"beam_target":-1,"beam_time":0.0,"beam_clock":0.0,"summon":"","expires":INF}
	if g.balance.abilities.has(base.id):
		var spec: Dictionary = g.progression.special(g,base.id)
		if spec.trigger == "autoCharge":
			actor.charge = float(spec.get("chargeSeconds",g.balance.combat.specialChargeSeconds))*minf(1.0,1.0 if g._owns("D-T5-4") else g._sum("chargeStart"))
		actor.shield = float(base.hp)*g._sum("startShield")
		actor.shield_until = INF if actor.shield > 0 else 0.0
	g.next_uid += 1
	return actor

static func _spawn_summon(g, owner: Dictionary, kind: String, p: Vector2, cap: int, temporary: bool = false) -> Dictionary:
	var active = g.heroes.filter(func(h): return h.hp > 0 and h.summon == kind and h.get("owner",-1) == owner.uid and not h.get("temporary_army",false))
	if not temporary and active.size() >= cap:
		active[0].hp = 0.0
	var spec: Dictionary = g.progression.special(g,owner.base.id)
	var base: Dictionary = g.balance.summons[kind].duplicate(true)
	var lifetime = 0.0
	if kind == "hound":
		base.hp = spec.houndHealth
		base.damage = spec.houndDamage
		base.speed = spec.houndAttackSpeed
		base.walk = spec.houndWalkSpeed
		lifetime = float(spec.houndLifetimeSeconds)
	else:
		base.hp = spec.undeadHealth
		base.damage = spec.undeadDamage
		lifetime = float(spec.undeadLifetimeSeconds)
	base.hp = float(base.hp)*(1.0+g._sum("summonAll")+g._sum("summonHP",kind))
	base.damage = float(base.damage)*(1.0+g._sum("summonAll")+g._sum("summonDamage",kind))
	var counter = "hounds_summoned" if kind == "hound" else "undead_raised"
	if not temporary:
		owner[counter] = int(owner.get(counter,0))+1
	if not temporary and ((kind == "hound" and g.design_rules.has(g,"beastmaster",16) and owner[counter]%(2 if g.design_rules.has(g,"beastmaster",22) else 3)==0) or (kind=="undead" and g.design_rules.has(g,"necromancer",16) and owner[counter]%5==0)):
		base.hp += float(g.balance.summons[kind].hp)
		base.damage += float(g.balance.summons[kind].damage)
		base.name = "Alpha Hound" if kind == "hound" else "Death Knight"
	if kind=="undead":
		base.speed *= 1.0+g._sum("summonRate","undead")
	var summon = g._new_actor(base,p)
	summon.summon = kind
	summon.owner = owner.uid
	summon.owner_hero = owner.base.id
	summon.expires = g.elapsed+(15.0 if temporary else lifetime)
	summon.temporary_army = temporary
	summon.cd = 0.2
	g.heroes.append(summon)
	return summon

static func _stage_data(g) -> Dictionary:
	return g.balance.stages[g.stage-1]

static func _effective_prestige(g) -> int:
	return g.test_prestige if g.sandbox else g.prestige

static func _signature_scale(g) -> float:
	return pow(1.08,g._effective_prestige())*(float(g.campaign.wave(g.endless_wave).damage) if g._endless_active() else 1.0)

static func _scaled(g, stats: Dictionary, mutated: bool = false) -> Dictionary:
	var out = stats.duplicate(true)
	var mult = pow(1.08,g._effective_prestige())*(2.0 if mutated else 1.0)
	var w = g.campaign.wave(g.endless_wave) if g._endless_active() else {"hp":1.0,"damage":1.0,"speed":1.0}
	var rate = pow(1.02,g._effective_prestige())*float(w.speed)
	out.hp = float(stats.hp)*mult*float(w.hp)*(1.5 if g.black_market.owns("Blood Moon") else 1.0)
	out.damage = float(stats.damage)*mult*float(w.damage)
	out.speed = float(stats.speed)*rate
	out.attackPeriod = float(stats.get("attackPeriod",1.0))/rate
	out.firstDelay = float(stats.get("firstDelay",0.65))/rate
	return out

static func _spaced(g, pool: Array, count: int) -> Array:
	var result: Array = []
	var n = mini(count,pool.size())
	for i in range(n):
		result.append(pool[int(floor((i+0.5)*pool.size()/n))])
	return result

static func _plan_wave(g, family: int,total: int,p: int,protected: bool) -> Array:
	var result: Array = []
	result.resize(total)
	result.fill("basic")
	if protected:
		return result
	var unlock = ceili(family/2.0)
	var share = minf(0.18,0.04+0.03*(p-unlock)) if p >= unlock else 0.0
	var quota = roundi(total*share)
	var opening = ceili(total*0.30)
	var surge = ceili(total*0.85)
	var mid: Array = range(opening,surge)
	var late: Array = range(surge,total)
	var mid_count = mini(mid.size(),roundi(quota*0.7))
	for index in g._spaced(mid,mid_count)+g._spaced(late,quota-mid_count):
		result[index] = "elite"
	var available: Array = []
	for i in range(total):
		if result[i] == "basic":
			available.append(i)
	for index in g._spaced(available,maxi(0,p-3)):
		result[index] = "mutated"
	return result

static func _spawn(g, boss: bool, kind: String = "basic") -> Dictionary:
	var raw: Dictionary = g._stage_data().boss if boss else (g._stage_data().elite if kind == "elite" else g._stage_data().basic)
	var family = int(g.campaign.wave(g.endless_wave).boss) if boss and g._endless_active() else g.stage
	if g._endless_active():
		raw = g.campaign.boss_stats(g,family) if boss else g.campaign.normal_stats(g,g.stage,kind == "elite")
	elif boss and g.stage == 10:
		raw = raw.phases[0]
	var stats = g._scaled(raw,kind == "mutated")
	var half = g.FIELD.size / g.SCALE / 2.0 - Vector2.ONE
	var p = Vector2.ZERO
	if g.rng.randf() < 0.55:
		p = Vector2(half.x * (-1 if g.rng.randf() < 0.5 else 1), g.rng.randf_range(-half.y, half.y))
	else:
		p = Vector2(g.rng.randf_range(-half.x, half.x), half.y * (-1 if g.rng.randf() < 0.5 else 1))
	if kind == "elite" and g.stage == 8:
		p = Vector2.from_angle(g.rng.randf()*TAU)*g.rng.randf_range(2.6,4.2)
	var e = g._make_enemy(stats,p,boss,kind)
	if boss:
		e.stage = family
		g.boss_rules.init(g,e)
		if g._owns("R-G08"):
			for h in g.heroes:
				if h.hp > 0 and h.summon == "":
					g.early_upgrades.shield(g,h,float(h.base.hp)*0.15,5)
	return e

static func _spawn_faction(g, index: int) -> Dictionary:
	var family = int(g.campaign.wave(g.endless_wave).boss) if g._endless_active() else g.stage
	var stats = g._scaled(g.campaign.legion(g,family,index))
	var e = g._make_enemy(stats,Vector2(g.FIELD.size.x/g.SCALE/2.0-1.0,0),true,"boss")
	e.faction = true
	e.faction_index = index
	e.kind = "faction"
	e.stage = family
	e.first_shield = index == 0
	e.next_ability = g.elapsed+10.0
	return e

static func _make_enemy(g, stats: Dictionary,p: Vector2,boss: bool,kind: String) -> Dictionary:
	var elite = kind == "elite"
	var generated = not kind in ["basic","elite","mutated","boss"]
	var delay = [10.0,6.0,INF,12.0,9.0,11.0,INF,INF,9.0,10.0][g.stage-1] if elite else (10.0 if g.stage == 9 else INF)
	var e = {"p":p,"hp":float(stats.hp),"max_hp":float(stats.hp),"damage":float(stats.damage),"speed":float(stats.speed),"period":float(stats.attackPeriod),"cd":float(stats.get("firstDelay",0.65)),"boss":boss,"uid":g.next_uid,"stage":g.stage,"kind":"boss" if boss else kind,"elite":elite,"mutated":kind == "mutated","generated":generated,"phase":1,"next_ability":g.elapsed+delay,"first_shield":g.stage == 5 and not boss and not elite and not generated,"ethereal":g.stage == 8 and not boss and not elite and not generated}
	g.next_uid += 1
	g.enemies.append(e)
	return e

static func _spawn_generated(g, owner: Dictionary,raw: Dictionary,kind: String,offset: Vector2) -> Dictionary:
	var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE
	var e = g._make_enemy(g._scaled(raw),(Vector2(owner.p)+offset).clamp(-half,half),false,kind)
	e.owner = owner.uid
	e.stage = owner.stage
	return e

static func _scheduled_kind(g, index: int) -> String:
	var kind: String = g.wave_plan[index] if index < g.wave_plan.size() else "basic"
	var cap = 2 if g.stage <= 4 else (3 if g.stage <= 8 else 4)
	if kind == "elite" and g.enemies.filter(func(e): return e.hp > 0 and e.get("elite",false)).size() >= cap:
		return "basic"
	return kind

static func _interval(g) -> float:
	var w: Dictionary = g.balance.spawn.wavePhases
	var p = float(g.spawned) / maxf(1.0, float(g._wave_slots())-1.0)
	if p < float(w.openingFraction):
		return g._endless_interval(lerpf(float(w.openingStart),float(w.openingEnd),p/float(w.openingFraction)))
	if p < float(w.middleEndFraction):
		return g._endless_interval(lerpf(float(w.openingEnd),float(w.middleEnd),(p-float(w.openingFraction))/(float(w.middleEndFraction)-float(w.openingFraction))))
	return g._endless_interval(float(w.finalInterval))

static func _endless_interval(g, value: float) -> float:
	return maxf(0.45,value*0.85) if g._endless_active() else value

