extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent status system. The world owns authoritative state.

static func _bleed(g, target, h):
	if target.hp <= 0:
		return
	var effects: Array = ActorFields.read_field(target,"bleeds",[])
	var matches = effects.filter(func(b): return b.owner == h.uid)
	if matches.size() >= (3 if g._owns("O-2-H-A3") else 1):
		matches.sort_custom(func(a,b): return a.left < b.left)
		effects.erase(matches[0])
	var duration = 3.75 if g._owns("O-4-G2") else 3.0
	effects.append({"owner":h.uid,"left":duration,"clock":0.0,"damage":float(h.base.damage)*0.25*0.5/duration*(1.5 if g._owns("O-2-H-A2") else 1.0)})
	target.bleeds = effects

static func _step_effects(g, delta: float):
	g.early_upgrades.tick(g,delta)
	# Delayed hits retain source credit even if their caster has died.
	for i in range(g.pending_hits.size()-1,-1,-1):
		var hit: Dictionary = g.pending_hits[i]
		if float(hit.at) <= g.elapsed:
			var caster = g.early_upgrades.actor(g,int(hit.get("owner",-1)))
			if hit.hero != "priest" or (not caster.is_empty() and float(ActorFields.read_field(caster,"root_until",0)) <= g.elapsed and float(ActorFields.read_field(caster,"control_until",0)) <= g.elapsed):
				if hit.hero == "priest" and g.design_rules.has(g,"priest",11):
					hit.target.priest_brand_until = g.elapsed+3.0
				var mult = 1.0
				g._damage(hit.target,float(hit.damage)*mult,hit.hero,int(hit.get("owner",-1)))
			g.pending_hits.remove_at(i)
	for e in g.enemies:
		var bleed_counts: Dictionary = {}
		for stack in ActorFields.read_field(e,"bleeds",[]):
			bleed_counts[stack.owner] = int(bleed_counts.get(stack.owner,0))+1
		for b in ActorFields.read_field(e,"bleeds",[]):
			var active = minf(delta,float(b.left))
			b.left -= active
			b.clock += active
			while float(b.clock)+0.000001 >= 0.5:
				b.clock -= 0.5
				var mult = (1.25 if g._owns("O-2-H-A4") and int(bleed_counts.get(b.owner,0)) >= 3 else 1.0)*(1.25 if g._owns("R-HUN-B") and e.boss else 1.0)
				if g._owns("O-2-H-B5") and g.traps.any(func(t): return t.get("owner",-1) == b.owner and Vector2(t.p).distance_to(e.p) <= t.radius):
					mult *= 1.5
				g._damage(e,float(b.damage)*mult,"hunter",b.owner,"hunterBleed")
		e.bleeds = ActorFields.read_field(e,"bleeds",[]).filter(func(b): return float(b.left) > 0.000001)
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
	if g._owns("O-2-H-B3"):
		for t in g.traps:
			var owner = g.early_upgrades.actor(g,int(t.get("owner",-1)))
			if owner.is_empty():
				continue
			for e in g._nearby(t.p,float(t.radius)):
				var key = ActorFields.read_field(e,"uid",e.p)
				if not key in t.seen:
					t.seen.append(key)
					g._bleed(e,owner)
	g.design_rules.tick(g,delta)

