extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const HeroState = preload("res://core/entities/hero_state.gd")
const EnemyState = preload("res://core/entities/enemy_state.gd")
# Scene-independent battle system. The world owns authoritative state.

static func _simulate_tick(g, delta: float):
	var combat: CombatState = g.combat_state
	combat.elapsed += delta
	g.actions.tick(g,delta)
	g.boss_rules.tick(g,delta)
	for zone in combat.enemy_zones:
		var active = clampf(float(zone.expires)-(combat.elapsed-delta),0.0,delta)
		for h in combat.heroes:
			if h.hp > 0 and Vector2(h.p).distance_to(zone.p) <= float(zone.radius):
				g._hit_hero(h,float(zone.dps)*active)
	if not combat.enemy_zones.is_empty():
		combat.enemy_zones = combat.enemy_zones.filter(func(z): return float(z.expires) > combat.elapsed)
	if not combat.totems.is_empty():
		combat.totems = combat.totems.filter(func(t): return t.hp > 0 and float(t.expires) > combat.elapsed)
	for h in combat.heroes:
		if h.summon != "" and float(h.expires) <= combat.elapsed:
			h.hp = 0.0
	g._prune_summons()
	g._step_effects(delta)
	var slots = g._wave_slots()
	if combat.spawned < slots:
		combat.spawn_clock -= delta
		if combat.spawn_clock <= 0.0:
			g._spawn(false,g._scheduled_kind(combat.spawned))
			combat.spawned += 1
			combat.spawn_clock += g._interval()
	elif combat.enemies.is_empty() and not combat.boss_spawned:
		combat.boss_wait += delta
		if combat.boss_wait >= float(g.balance.spawn.bossClearDelay):
			combat.boss_wait = 0.0
			if combat.faction_eligible and combat.faction_spawned < 3:
				g._spawn_faction(combat.faction_spawned)
				combat.faction_spawned += 1
			elif g._endless_active() and int(g.campaign.wave(g.endless_wave).boss) == 0:
				g._finish(true)
				return
			else:
				g._spawn(true)
				combat.boss_spawned = true
	combat.enemy_index.rebuild(combat.enemies)
	combat.enemy_index_active = true
	# Snapshot only the count: newly summoned actors begin acting next tick, as before.
	var hero_count = combat.heroes.size()
	for i in range(hero_count):
		var h: HeroState = combat.heroes[i]
		if h.hp <= 0:
			continue
		if h.root_until > combat.elapsed:
			continue
		if h.control_until > combat.elapsed:
			var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE
			g._move_hero(h,(Vector2(h.p)+Vector2.from_angle(float(h.control_angle))*float(h.base.walk)*delta).clamp(-half,half))
			continue
		g._hero_special(h,delta)
		h.cd = maxf(0.0,h.cd-delta)
		var target = g._summon_target(h) if h.summon != "" else g._hero_target(h)
		if target.is_empty():
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
			continue
		var distance = h.p.distance_to(target.p)
		var bear = h.base.id == "druid" and float(h.bear_until) > combat.elapsed
		var reach = 1.3 if bear else float(h.base.range)
		if target.boss and (bear or float(h.base.range) <= 2.15):
			reach += 0.4
		if distance > reach:
			g._move_hero(h,h.p.move_toward(target.p,float(h.base.walk)*delta))
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
		elif h.base.id == "necromancer" and h.summon=="":
			g._beam(h,target,delta)
		elif h.cd <= 0.0:
			g._basic_attack(h,target)
	combat.enemy_index_active = false
	combat.hero_index.rebuild(combat.heroes)
	combat.hero_index_active = true
	var enemy_count = combat.enemies.size()
	for i in range(enemy_count):
		var e: EnemyState = combat.enemies[i]
		if e.hp <= 0 or e.capturing > 0:
			continue
		if e.stun > 0:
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
			elif e.stage == 6 and e.dash_ready <= combat.elapsed and e.p.distance_to(goal) > reach and e.p.distance_to(goal) <= 2.5:
				g._move_enemy(e,e.p.move_toward(goal,minf(2.0,e.p.distance_to(goal)-reach+0.02)))
				e.dash_ready = combat.elapsed+5.0
				g._hit_hero(target,float(e.damage),false,e)
				e.cd = e.period
				continue
		if e.p.distance_to(goal) > reach:
			if e.stage != 1 or e.boss or e.elite or fmod(combat.elapsed+int(e.uid)*0.17,0.8) < 0.36:
				var hop = 0.8/0.36 if e.stage == 1 and not e.boss and not e.elite else 1.0
				g._move_enemy(e,e.p.move_toward(goal,float(e.speed)*delta*minf(g._slow_at(e.p),1.0-g.design_rules.mark_value(g,e,"slow"))*hop))
		else:
			e.cd -= delta
			if e.ethereal and e.cd <= 0.25:
				e.vulnerable_until = combat.elapsed+0.25
			if e.cd <= 0.0:
				if e.ethereal:
					e.vulnerable_until = combat.elapsed+1.05
				var amount = float(e.damage)*(1.0-e.weak_amount if e.weak_until>combat.elapsed else 1.0)*(1.5 if e.ritual_until > combat.elapsed else 1.0)
				if target.is_empty():
					g._tower_hit(amount)
				elif not totem.is_empty():
					g.design_rules.hit_totem(g,totem,amount)
				else:
					g._hit_hero(target,amount,false,e)
				e.cd += float(e.period)
	combat.hero_index_active = false
	# Enemy movement has finished; rebuild before projectile collision queries.
	if not combat.shots.is_empty() or combat.shot_clock<=delta:
		combat.enemy_index.rebuild(combat.enemies)
		combat.enemy_index_active = true
	g._step_tower(delta)
	combat.enemy_index_active = false
	g._resolve_deaths()
	if combat.tower_hp <= 0.0:
		g._finish(false)
	elif combat.boss_spawned and combat.enemies.is_empty():
		if combat.boss_reward_pending:
			combat.boss_reward_pending = false
			combat.kills += 1
			g._income_reward(int(g.balance.economy.renownByStage[g.stage-1])*int(g.balance.economy.renownBossMultiplier))
			if not g.sandbox and g._endless_active():
				g.shards += 1.0
		g._finish(true)

