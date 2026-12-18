extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
const HeroState = preload("res://core/entities/hero_state.gd")
const EnemyState = preload("res://core/entities/enemy_state.gd")
# Scene-independent damage system. The world owns authoritative state.

static func _damage(g, e: EnemyState, amount: float, hero_id: String, owner: int = -1, kind: String = "direct") -> float:
	var combat: CombatState = g.combat_state
	if e.hp <= 0 or amount <= 0:
		return 0.0
	if e.ethereal and e.vulnerable_until <= combat.elapsed:
		return 0.0
	if e.first_shield:
		e.first_shield = false
		if not g.simulation_mode and g.visual_events_enabled:
			g.visual_event.emit("block",e.p,{})
		return 0.0
	if e.stage == 10 and not e.boss and not e.elite and not e.generated:
		var count: int = 0
		if combat.enemy_index_active:
			count = combat.enemy_index.count_radius(e.p,1.7,func(a): return a != e and a.hp > 0 and a.stage == 10 and not a.boss and not a.elite and not a.generated,4)
		else:
			for a in combat.enemies:
				if a != e and a.hp > 0 and a.stage == 10 and not a.boss and not a.elite and not a.generated and Vector2(a.p).distance_to(e.p) <= 1.7:
					count += 1
					if count >= 4:
						break
		amount *= 1.0-minf(0.4,0.1*count)
	amount *= 1.0+g.design_rules.mark_value(g,e,"amp")
	if e.bash_until>combat.elapsed:
		amount *= 1.25
	if hero_id != "" and hero_id != "priest" and e.priest_brand_until>combat.elapsed:
		amount *= 1.25 if g.design_rules.has(g,"priest",19) else 1.15
	var actual = minf(float(e.hp),amount)
	e.hp -= amount
	var source_actor = g._hero_by_uid(owner) if owner>=0 else {}
	var spectral = not source_actor.is_empty() and source_actor.summon=="spectral"
	e.last_hero = "" if spectral else hero_id
	e.last_owner = owner
	e.last_kind = "spectral" if spectral else kind
	if hero_id != "" and kind == "direct":
		var hits: Dictionary = e.direct_hits
		hits[owner if owner >= 0 else hero_id] = combat.elapsed
		e.direct_hits = hits
	if not g.simulation_mode and g.visual_events_enabled and kind not in ["burn","poison","bleed","beam","status"]:
		g.visual_event.emit("impact",e.p,{"hero":hero_id,"amount":actual})
	return actual

static func _timed_damage(g, h,amount: float) -> float:
	return amount*float(h.base.get("skin_multiplier",1.0))

static func _heal(g, h: HeroState, amount: float) -> float:
	if h.hp <= 0:
		return 0.0
	var actual = minf(maxf(0.0,float(h.base.hp)-float(h.hp)),maxf(0.0,amount))
	h.hp += actual
	if actual>=0.5 and not g.simulation_mode and g.visual_events_enabled:
		g.visual_event.emit("heal",h.p,{"amount":actual})
	return actual

static func _hit_hero(g, h: HeroState, amount: float, linked: bool = false, source = {}):
	var combat: CombatState = g.combat_state
	if h.hp <= 0 or amount <= 0 or h.rescue_until > combat.elapsed:
		return
	amount = g.design_rules.incoming(g,h,amount,source)
	if h.aegis_guard_until>combat.elapsed:
		amount *= 0.75
	if float(h.shield_until)<=combat.elapsed:
		h.shield = 0.0
		h.aegis_owner = -1
		h.bash_shield = false
	var absorbed = minf(float(h.shield),amount)
	h.shield -= absorbed
	if absorbed>0 and h.shield<=0:
		g.design_rules.shield_broken(g,h)
	var before = float(h.hp)
	h.hp = maxf(0.0,before-amount+absorbed)
	if not g.simulation_mode and g.visual_events_enabled:
		if absorbed>0.0:
			g.visual_event.emit("block",h.p,{"amount":absorbed})
		if before>h.hp:
			g.visual_event.emit("impact",h.p,{"amount":before-h.hp})
	g.design_rules.after_hit(g,h,before,source)
	if h.hp<=0 and g.black_market.revive(h):
		g.last_message = "Phoenix Feather revived "+str(h.base.name)
	if h.hp<=0:
		if not g.sandbox and h.summon=="" and not source.is_empty() and ActorFields.read_field(source,"elite",false) and int(ActorFields.read_field(source,"stage",0))==3:
			g.pending_theft += 1
			g._save_progress()
		g.actions.down(g,h,source)
	if not linked:
		g.boss_rules.share(g,h,maxf(0.0,before-float(h.hp)))

static func _tower_hit(g, amount: float):
	var combat: CombatState = g.combat_state
	amount = g.black_market.absorb(amount)
	combat.tower_hp = maxf(0.0,combat.tower_hp-maxf(0.0,amount))
	if amount>0.0 and not g.simulation_mode and g.visual_events_enabled:
		g.visual_event.emit("impact",Vector2.ZERO,{"amount":amount,"hero":"tower"})

