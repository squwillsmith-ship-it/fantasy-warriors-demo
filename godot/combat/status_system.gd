extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent status system. The world owns authoritative state.

static func _bleed(g, target, h):
	if target.hp <= 0:
		return
	var effects: Array = ActorFields.read_field(target,"bleeds",[])
	var matches = effects.filter(func(b): return b.owner == h.uid)
	if matches.size() >= 1:
		matches.sort_custom(func(a,b): return a.left < b.left)
		effects.erase(matches[0])
	var duration = 3.0
	effects.append({"owner":h.uid,"left":duration,"clock":0.0,"damage":float(h.base.damage)*0.25*0.5/duration})
	target.bleeds = effects
	g.effect_registry.refresh(target)

static func _step_effects(g, delta: float):
	g.early_upgrades.tick(g,delta)
	# Delayed hits retain source credit even if their caster has died.
	if g.hit_scheduler.should_process(g.pending_hits,g.elapsed):
		for i in range(g.pending_hits.size()-1,-1,-1):
			var hit = g.pending_hits[i]
			var owner: int = int(hit.get("owner",-1)) if hit is Dictionary else hit.owner
			if float(hit.at) <= g.elapsed:
				var caster = g.early_upgrades.actor(g,owner)
				if hit.hero != "priest" or (not caster.is_empty() and float(ActorFields.read_field(caster,"root_until",0)) <= g.elapsed and float(ActorFields.read_field(caster,"control_until",0)) <= g.elapsed):
					if hit.hero == "priest" and g.design_rules.has(g,"priest",11):
						hit.target.priest_brand_until = g.elapsed+3.0
					var mult = 1.0
					g._damage(hit.target,float(hit.damage)*mult,hit.hero,owner)
				g.pending_hits.remove_at(i)
	for e in g._bleed_targets():
		if e.bleeds.is_empty():
			g.effect_registry.refresh(e)
			continue
		for b in e.bleeds:
			var active = minf(delta,float(b.left))
			b.left -= active
			b.clock += active
			while float(b.clock)+0.000001 >= 0.5:
				b.clock -= 0.5
				g._damage(e,float(b.damage),"hunter",b.owner,"hunterBleed")
		e.bleeds = e.bleeds.filter(func(b): return float(b.left) > 0.000001)
		g.effect_registry.refresh(e)
	var patches: Dictionary = {}
	for zone in g.hazards:
		var active = minf(delta,float(zone.left))
		zone.left -= active
		for e in g._nearby(zone.p,float(zone.radius)):
			var key = str(ActorFields.read_field(e,"uid",e.p))+":"+str(zone.get("owner",zone.hero))
			var amount = float(zone.dps)*active
			if not patches.has(key) or amount > float(patches[key].amount):
				patches[key] = {"target":e,"zone":zone,"amount":amount}
	for record in patches.values():
		g._damage(record.target,float(record.amount),record.zone.hero,int(record.zone.get("owner",-1)),"status")
		if record.target.hp <= 0 and record.zone.get("no_doom",false):
			record.target.no_doom_proc = true
	g.hazards = g.hazards.filter(func(z): return float(z.left) > 0.000001)
	g.traps = g.traps.filter(func(t): return float(t.until) > g.elapsed)
	g.design_rules.tick(g,delta)

