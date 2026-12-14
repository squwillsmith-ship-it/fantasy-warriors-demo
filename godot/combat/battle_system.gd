extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent battle system. The world owns authoritative state.

static func _simulate_tick(g, delta):
	g.elapsed += delta
	g.actions.tick(g,delta)
	g.boss_rules.tick(g,delta)
	for zone in g.enemy_zones:
		var active = clampf(float(zone.expires)-(g.elapsed-delta),0.0,delta)
		for h in g.heroes:
			if h.hp > 0 and Vector2(h.p).distance_to(zone.p) <= float(zone.radius):
				g._hit_hero(h,float(zone.dps)*active)
	g.enemy_zones = g.enemy_zones.filter(func(z): return float(z.expires) > g.elapsed)
	g.totems = g.totems.filter(func(t): return t.hp > 0 and float(t.expires) > g.elapsed)
	for h in g.heroes:
		if h.summon != "" and float(h.expires) <= g.elapsed:
			if h.hp > 0 and h.summon == "undead" and g._owns("R-NEC-D"):
				var owner = g.early_upgrades.actor(g,int(h.owner))
				if not owner.is_empty() and g.early_upgrades.cooldown(g,owner,"last_undead_expiry",1):
					g._heal(owner,float(owner.base.hp)*0.03)
			h.hp = 0.0
	g.heroes = g.heroes.filter(func(h): return h.summon == "" or h.hp > 0)
	g._step_effects(delta)
	var slots = g._wave_slots()
	if g.spawned < slots:
		g.spawn_clock -= delta
		if g.spawn_clock <= 0.0:
			g._spawn(false,g._scheduled_kind(g.spawned))
			g.spawned += 1
			g.spawn_clock += g._interval()
	elif g.enemies.is_empty() and not g.boss_spawned:
		g.boss_wait += delta
		if g.boss_wait >= float(g.balance.spawn.bossClearDelay):
			g.boss_wait = 0.0
			if g.faction_eligible and g.faction_spawned < 3:
				g._spawn_faction(g.faction_spawned)
				g.faction_spawned += 1
			elif g._endless_active() and int(g.campaign.wave(g.endless_wave).boss) == 0:
				g._finish(true)
				return
			else:
				g._spawn(true)
				g.boss_spawned = true
	g.enemy_index.rebuild(g.enemies)
	g.enemy_index_active = true
	# Snapshot only the count: newly summoned actors begin acting next tick, as before.
	var hero_count = g.heroes.size()
	for i in range(hero_count):
		var h = g.heroes[i]
		if h.hp <= 0:
			continue
		if float(ActorFields.read_field(h,"root_until",0.0)) > g.elapsed:
			continue
		if float(ActorFields.read_field(h,"control_until",0.0)) > g.elapsed:
			var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE
			h.p = (Vector2(h.p)+Vector2.from_angle(float(h.control_angle))*float(h.base.walk)*delta).clamp(-half,half)
			continue
		g._hero_special(h,delta)
		h.cd = maxf(0.0,h.cd-delta)
		var target = g._summon_target(h) if h.summon != "" else g._hero_target(h)
		if target.is_empty():
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
			continue
		var distance = h.p.distance_to(target.p)
		var bear = h.base.id == "druid" and float(h.bear_until) > g.elapsed
		var reach = 1.3 if bear else float(h.base.range)
		if target.boss and (bear or float(h.base.range) <= 2.15):
			reach += 0.4
		if distance > reach:
			h.p = h.p.move_toward(target.p,float(h.base.walk)*delta)
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
		elif h.base.id == "necromancer" and h.summon=="":
			g._beam(h,target,delta)
		elif h.cd <= 0.0:
			g._basic_attack(h,target)
	g.enemy_index_active = false
	g.hero_index.rebuild(g.heroes)
	g.hero_index_active = true
	var enemy_count = g.enemies.size()
	for i in range(enemy_count):
		var e = g.enemies[i]
		if e.hp <= 0 or int(ActorFields.read_field(e,"capturing",0)) > 0:
			continue
		if float(ActorFields.read_field(e,"stun",0.0)) > 0:
			e.stun = maxf(0.0,float(e.stun)-delta)
			continue
		if g._enemy_special(e,delta):
			continue
		var totem = g._totem_target(e.p)
		var target = totem if not totem.is_empty() else g._enemy_target(e.p)
		var goal = Vector2.ZERO if target.is_empty() else Vector2(target.p)
		var reach = 1.1 if target.is_empty() else 0.75
		if not target.is_empty() and totem.is_empty() and not e.boss and not e.elite and not e.generated:
			if e.stage == 4:
				reach = 3.0
			elif e.stage == 7:
				reach = 3.5
			elif e.stage == 6 and float(ActorFields.read_field(e,"dash_ready",0.0)) <= g.elapsed and e.p.distance_to(goal) > reach and e.p.distance_to(goal) <= 2.5:
				e.p = e.p.move_toward(goal,minf(2.0,e.p.distance_to(goal)-reach+0.02))
				e.dash_ready = g.elapsed+5.0
				g._hit_hero(target,float(e.damage),false,e)
				e.cd = e.period
				continue
		if e.p.distance_to(goal) > reach:
			if e.stage != 1 or e.boss or e.elite or fmod(g.elapsed+int(e.uid)*0.17,0.8) < 0.36:
				var hop = 0.8/0.36 if e.stage == 1 and not e.boss and not e.elite else 1.0
				e.p = e.p.move_toward(goal,float(e.speed)*delta*minf(g._slow_at(e.p),1.0-g.design_rules.mark_value(g,e,"slow"))*hop)
		else:
			e.cd -= delta
			if ActorFields.read_field(e,"ethereal",false) and e.cd <= 0.25:
				e.vulnerable_until = g.elapsed+0.25
			if e.cd <= 0.0:
				if ActorFields.read_field(e,"ethereal",false):
					e.vulnerable_until = g.elapsed+1.05
				var amount = float(e.damage)*(1.0-float(ActorFields.read_field(e,"weak_amount",0.15)) if float(ActorFields.read_field(e,"weak_until",0.0))>g.elapsed else 1.0)*(1.5 if float(ActorFields.read_field(e,"ritual_until",0.0)) > g.elapsed else 1.0)
				if target.is_empty():
					g._tower_hit(amount)
				elif not totem.is_empty():
					g.design_rules.hit_totem(g,totem,amount)
				else:
					g._hit_hero(target,amount,false,e)
				e.cd += float(e.period)
	g.hero_index_active = false
	# Enemy movement has finished; rebuild before projectile collision queries.
	if not g.shots.is_empty() or g.shot_clock<=delta:
		g.enemy_index.rebuild(g.enemies)
		g.enemy_index_active = true
	g._step_tower(delta)
	g.enemy_index_active = false
	g._resolve_deaths()
	if g.tower_hp <= 0.0:
		g._finish(false)
	elif g.boss_spawned and g.enemies.is_empty():
		if g.boss_reward_pending:
			g.boss_reward_pending = false
			g.kills += 1
			g._income_reward(int(g.balance.economy.renownByStage[g.stage-1])*int(g.balance.economy.renownBossMultiplier))
			if not g.sandbox and g._endless_active():
				g.shards += 1.0
		g._finish(true)

