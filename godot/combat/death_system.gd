extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent death system. The world owns authoritative state.

static func _on_enemy_death(g, e):
	g.design_rules.death(g,e)
	if e.boss or bool(ActorFields.read_field(e,"generated",false)):
		return
	if int(ActorFields.read_field(e,"stage",0))==2 and not ActorFields.read_field(e,"elite",false):
		g.enemy_zones.append({"p":e.p,"radius":1.0,"expires":g.elapsed+2.0,"dps":g._signature_scale()})
	if ActorFields.read_field(e,"last_kind","")=="spectral":
		return
	var necros = g.heroes.filter(func(h): return h.hp>0 and h.base.id=="necromancer" and h.summon=="")
	if necros.is_empty():
		return
	var owner = necros[g.necro_round_robin%necros.size()]
	var number = 1
	# Soul Harvest belongs to the living beam killer, not the round-robin recipient.
	if g.design_rules.has(g,"necromancer",23) and ActorFields.read_field(e,"last_kind","")=="beam":
		for necro in necros:
			if necro.uid==int(ActorFields.read_field(e,"last_owner",-1)):
				owner = necro
				number = 2
				break
	if number==1:
		g.necro_round_robin = (g.necro_round_robin+1)%necros.size()
	var cap = int(g.progression.special(g,"necromancer").undeadCapacity)
	for i in range(number):
		g._spawn_summon(owner,"undead",e.p,cap)
	if g.design_rules.has(g,"necromancer",24) and ActorFields.read_field(owner,"undead_raised",0)>=30 and not ActorFields.read_field(owner,"army_called",false):
		owner.army_called = true
		for i in range(12):
			g._spawn_summon(owner,"undead",e.p+Vector2.from_angle(i*TAU/12)*0.7,cap,true)

static func _resolve_deaths(g):
	# Transform before reward processing, even on a lethal hit.
	for e in g.enemies.duplicate():
		if e.boss and not ActorFields.read_field(e,"faction",false) and int(ActorFields.read_field(e,"stage",g.stage)) == 1 and e.hp <= float(e.max_hp)*0.5 and not g.boss_reward_pending:
			g.boss_reward_pending = true
			g.enemies.erase(e)
			for i in range(4):
				g._spawn_generated(e,g.balance.stages[0].basic,"king-split",Vector2.from_angle(TAU*i/4.0+0.4)*1.25)
			break
	for e in g.enemies.duplicate():
		if e.hp > 0:
			continue
		if e.boss and not ActorFields.read_field(e,"faction",false) and int(ActorFields.read_field(e,"stage",g.stage)) == 10 and int(ActorFields.read_field(e,"phase",1)) < 3:
			e.phase += 1
			# No queued direct hits or target-specific control survive rebirth.
			g.pending_hits = g.pending_hits.filter(func(hit): return hit.target.uid != e.uid)
			for key in ["stun","bash_until","weak_until","weak_amount","priest_brand_until","beast_focus","ritual_until","ritual_at","vulnerable_until"]:
				e.erase(key)
			for h in g.heroes:
				if h.beam_target==e.uid:
					g._beam(h,{},0.0)
			var stats = g._scaled(g.campaign.boss_stats(g,10,int(e.phase)) if g._endless_active() else g.balance.stages[9].boss.phases[int(e.phase)-1])
			e.hp = stats.hp
			e.max_hp = stats.hp
			e.damage = stats.damage
			e.speed = stats.speed
			e.period = stats.attackPeriod
			e.cd = 0.5
			e.last_hero = ""
			e.last_owner = -1
			e.last_kind = ""
			e.bleeds = []
			e.statuses = []
			e.direct_hits = {}
			e.no_burn_burst = false
			e.no_bleed_burst = false
			e.doom_marks = []
			e.bounty_marks = []
			e.no_doom_proc = false
			g.boss_rules.init(g,e)
			continue
		if ActorFields.read_field(e,"faction",false):
			if not g.sandbox:
				g.shards += 1.0
			g._reward(2+(1 if g._owns("R-E10") else 0))
			g.enemies.erase(e)
			continue
		if e.boss:
			g.boss_rules.die(g,e)
		if ActorFields.read_field(e,"kind","") == "decoy" and not ActorFields.read_field(e,"expired",false):
			for h in g._allies_near(e.p,1.2):
				g._hit_hero(h,1.5*g._signature_scale())
		if ActorFields.read_field(e,"elite",false) and int(ActorFields.read_field(e,"stage",0)) == 8:
			for i in range(3):
				g._spawn_generated(e,{"hp":6,"damage":2,"speed":1.2,"attackPeriod":1},"skeleton",Vector2.from_angle(TAU*i/3.0))
		if not ActorFields.read_field(e,"expired",false):
			g._on_enemy_death(e)
		if not ActorFields.read_field(e,"generated",false):
			g.kills += 1
			if not e.boss:
				g.scheduled_kills += 1
			if not g.sandbox and (ActorFields.read_field(e,"mutated",false) or (e.boss and g._endless_active())):
				g.shards += 1.0
			if not g.sandbox and not e.boss and ActorFields.read_field(e,"last_hero","") != "" and g.heroes_by_id.has(e.last_hero):
				var id = e.last_hero
				var goal = int(g.catalog.skills.gateGoals.get(id,999999))
				g.class_kills[id] = int(g.class_kills.get(id,0))+1
				if int(g.class_kills[id]) == goal and g._owns("R-E07"):
					g._reward(1)
			var multiplier = int(g.balance.economy.renownBossMultiplier) if e.boss else (int(g.balance.economy.get("renownEliteMultiplier",2)) if ActorFields.read_field(e,"elite",false) else 1)
			g._income_reward(int(g.balance.economy.renownByStage[g.stage-1])*multiplier)
			if not g.sandbox and not e.boss and g._owns("O-4-G4"):
				g.knowledge_remainder += 1
				if g.knowledge_remainder >= 15:
					g.knowledge_remainder -= 15
					g._reward(5)
				g._save_progress()
		g.enemies.erase(e)

