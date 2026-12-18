extends RefCounted
const Movement = preload("res://combat/arcade_movement.gd")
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
			h.velocity = Vector2.ZERO
			continue
		if h.control_until > combat.elapsed:
			var goal = h.p+Vector2.from_angle(h.control_angle)*2.0
			if not Movement.legal(goal,h.radius,g.FIELD.size/g.SCALE/2.0):
				h.control_angle += 1.5
			Movement.steer(g,h,goal,delta,float(h.base.walk))
			continue
		var target = g._summon_target(h) if h.summon != "" else g._hero_target(h)
		g._hero_special(h,delta)
		if h.summon!="":
			h.cd = maxf(0.0,h.cd-delta)
		if target.is_empty() or target.hp<=0:
			h.windup = 0.0
			h.windup_target = -1
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
			if h.summon=="":
				Movement.patrol(g,h,delta)
			continue
		h.patrol_active = false
		var distance = h.p.distance_to(target.p)
		var bear = h.base.id == "druid" and h.bear_until > combat.elapsed
		var reach = 1.3 if bear else float(h.base.range)
		if target.boss and (bear or float(h.base.range) <= 2.15):
			reach += 0.4
		if distance > reach:
			h.windup = 0.0
			h.windup_target = -1
			Movement.steer(g,h,Movement.hero_goal(g,h,target,reach),delta,float(h.base.walk))
			if h.base.id == "necromancer" and h.summon=="":
				g._beam(h,{},delta)
			continue
		h.velocity = Vector2.ZERO
		if target.ethereal and target.vulnerable_until<=combat.elapsed:
			h.windup = 0.0
			h.windup_target = -1
			continue
		if h.base.id == "necromancer" and h.summon=="":
			g._beam(h,target,delta)
		elif h.summon!="":
			if h.cd<=0.0:
				g._basic_attack(h,target)
		elif h.windup>0.0:
			h.windup -= delta
			if h.windup<=0.0:
				var aimed = g._enemy_by_uid(h.windup_target)
				if not aimed.is_empty() and aimed.hp>0 and h.p.distance_to(aimed.p)<=reach+0.2:
					g._basic_attack(h,aimed)
				else:
					h.cd = g._hero_attack_cycle(h)
				h.cd *= 0.8
				h.windup_target = -1
		else:
			h.cd -= delta
			if h.cd<=0.0:
				h.windup = g._hero_attack_cycle(h)*0.2
				h.windup_target = target.uid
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
		var target_radius: float = 0.35 if not totem.is_empty() or target.is_empty() else target.radius
		var at_tower_edge = e.ethereal and Movement.near_tower(e.p,e.radius+0.40)
		var hero_reachable = not target.is_empty() and e.p.distance_to(target.p)<=e.radius+target_radius+0.22
		e.wraith_blocked_time = e.wraith_blocked_time+delta if at_tower_edge and totem.is_empty() and not hero_reachable else 0.0
		if e.wraith_blocked_time>=3.0:
			target = {}
		var goal: Vector2 = Movement.tower_approach(e) if target.is_empty() else target.p
		var distance: float = e.p.distance_to(goal)
		if target.is_empty() and Movement.near_tower(e.p,e.radius+0.34):
			distance = 0.0
		var reach: float = 0.34 if target.is_empty() else (e.radius+0.35 if not totem.is_empty() else e.radius+target_radius+0.22)
		if not target.is_empty() and totem.is_empty():
			if e.faction and e.faction_index==1:
				reach = 3.5
			elif not e.boss and not e.elite and not e.generated:
				if e.stage == 4:
					reach = 3.0
				elif e.stage == 7:
					reach = 3.5
				elif e.stage == 6 and e.dash_ready <= combat.elapsed and distance > reach and distance <= 2.5:
					var dash = e.p.move_toward(goal,minf(2.0,distance-reach+0.02))
					if Movement.legal(dash,e.radius,g.FIELD.size/g.SCALE/2.0) and not Movement.near_tower((e.p+dash)*0.5,e.radius):
						g._move_enemy(e,dash)
						e.dash_ready = combat.elapsed+5.0
						e.in_attack_range = true
						g._hit_hero(target,float(e.damage),false,e)
						e.cd = e.period
						continue
		if distance > reach:
			e.in_attack_range = false
			if e.stage != 1 or e.boss or e.elite or fmod(combat.elapsed+int(e.uid)*0.17,0.8) < 0.36:
				var hop = 0.8/0.36 if e.stage == 1 and not e.boss and not e.elite else 1.0
				Movement.steer(g,e,goal,delta,float(e.speed)*minf(g._slow_at(e.p),1.0-g.design_rules.mark_value(g,e,"slow"))*hop)
			else:
				e.velocity = Vector2.ZERO
		else:
			e.velocity = Vector2.ZERO
			if not e.in_attack_range:
				e.in_attack_range = true
				if not e.boss:
					e.cd = maxf(e.cd,e.first_delay)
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
				e.cd = float(e.period)
	combat.hero_index_active = false
	Movement.separate(g,combat.heroes,combat.enemies,combat.elapsed)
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

