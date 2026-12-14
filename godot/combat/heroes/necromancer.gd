extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Continuous Necromancer beam behavior.

static func beam(g, h, target, delta: float):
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
		g._damage(target,float(h.base.damage)*float(h.base.speed)*interval*mini(ticks,8)*(mult+bonus),"necromancer",h.uid,"beam")

