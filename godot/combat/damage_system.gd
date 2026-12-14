extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent damage system. The world owns authoritative state.

static func _damage(g, e, amount: float, hero_id: String, owner: int = -1, kind: String = "direct") -> float:
	if e.hp <= 0 or amount <= 0:
		return 0.0
	if bool(ActorFields.read_field(e,"ethereal",false)) and float(ActorFields.read_field(e,"vulnerable_until",0.0)) <= g.elapsed:
		return 0.0
	if bool(ActorFields.read_field(e,"first_shield",false)):
		e.first_shield = false
		if not g.simulation_mode and g.visual_event.has_connections():
			g.visual_event.emit("block",e.p,{})
		return 0.0
	if int(ActorFields.read_field(e,"stage",0)) == 10 and not e.boss and not ActorFields.read_field(e,"elite",false) and not ActorFields.read_field(e,"generated",false):
		var nearby = g.enemies.filter(func(a): return a != e and a.hp > 0 and int(ActorFields.read_field(a,"stage",0)) == 10 and not a.boss and not ActorFields.read_field(a,"elite",false) and not ActorFields.read_field(a,"generated",false) and Vector2(a.p).distance_to(e.p) <= 1.7)
		amount *= 1.0-minf(0.4,0.1*nearby.size())
	amount *= 1.0+g.design_rules.mark_value(g,e,"amp")
	if float(ActorFields.read_field(e,"bash_until",0))>g.elapsed:
		amount *= 1.25
	if hero_id != "" and hero_id != "priest" and float(ActorFields.read_field(e,"priest_brand_until",0))>g.elapsed:
		amount *= 1.25 if g.design_rules.has(g,"priest",19) else 1.15
	var actual = minf(float(e.hp),amount)
	e.hp -= amount
	var spectral = owner>=0 and g.heroes.any(func(h): return h.uid==owner and h.summon=="spectral")
	e.last_hero = "" if spectral else hero_id
	e.last_owner = owner
	e.last_kind = "spectral" if spectral else kind
	if hero_id != "" and kind == "direct":
		var hits: Dictionary = ActorFields.read_field(e,"direct_hits",{})
		hits[owner if owner >= 0 else hero_id] = g.elapsed
		e.direct_hits = hits
	if not g.simulation_mode and g.visual_event.has_connections() and kind not in ["burn","poison","bleed","beam","status"]:
		g.visual_event.emit("impact",e.p,{"hero":hero_id,"amount":actual})
	return actual

static func _timed_damage(g, h,amount: float) -> float:
	return amount*float(h.base.get("skin_multiplier",1.0))

static func _heal(g, h, amount: float) -> float:
	if h.hp <= 0:
		return 0.0
	var actual = minf(maxf(0.0,float(h.base.hp)-float(h.hp)),maxf(0.0,amount))
	h.hp += actual
	if actual>=0.5 and not g.simulation_mode and g.visual_event.has_connections():
		g.visual_event.emit("heal",h.p,{"amount":actual})
	return actual

static func _hit_hero(g, h, amount: float, linked: bool = false, source = {}):
	if h.hp <= 0 or amount <= 0 or float(ActorFields.read_field(h,"rescue_until",0.0)) > g.elapsed:
		return
	amount = g.design_rules.incoming(g,h,amount,source)
	if float(ActorFields.read_field(h,"aegis_guard_until",0))>g.elapsed:
		amount *= 0.75
	if float(h.shield_until)<=g.elapsed:
		h.shield = 0.0
		h.aegis_owner = -1
		h.bash_shield = false
	var absorbed = minf(float(h.shield),amount)
	h.shield -= absorbed
	if absorbed>0 and h.shield<=0:
		g.design_rules.shield_broken(g,h)
	var before = float(h.hp)
	h.hp = maxf(0.0,before-amount+absorbed)
	if not g.simulation_mode and g.visual_event.has_connections():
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
	amount = g.black_market.absorb(amount)
	g.tower_hp = maxf(0.0,g.tower_hp-maxf(0.0,amount))

