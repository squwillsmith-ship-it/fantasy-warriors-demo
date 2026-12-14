extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent enemy system. The world owns authoritative state.

static func _enemy_special(g, e,delta: float) -> bool:
	if ActorFields.read_field(e,"generated",false):
		if float(ActorFields.read_field(e,"expires",INF)) <= g.elapsed:
			e.expired = true
			e.hp = 0.0
			return true
		return e.kind == "decoy"
	if ActorFields.read_field(e,"faction",false):
		return g.campaign.faction_step(g,e)
	if e.boss:
		return g.boss_rules.step(g,e)
	var family = int(e.stage)
	if not e.elite:
		if family == 9:
			if float(ActorFields.read_field(e,"ritual_at",0.0)) > 0:
				if g.elapsed >= float(e.ritual_at):
					e.ritual_at = 0.0
					e.ritual_until = g.elapsed+4.0
					e.next_ability = g.elapsed+10.0
				return true
			if g.elapsed >= float(e.next_ability):
				e.ritual_at = g.elapsed+1.0
				return true
		return false
	if family == 4:
		if Vector2(e.p).length() <= 2.1:
			if float(ActorFields.read_field(e,"bomb_at",0.0)) == 0 and g.elapsed >= float(e.next_ability):
				e.bomb_at = g.elapsed+4.0
			if float(ActorFields.read_field(e,"bomb_at",0.0)) > 0 and g.elapsed >= float(e.bomb_at):
				e.bomb_at = 0.0
				e.next_ability = g.elapsed+12.0
				g._tower_hit(12.0*g._signature_scale())
		else:
			e.p = Vector2(e.p).move_toward(Vector2.ZERO,float(e.speed)*delta)
		return true
	if family == 8:
		return true
	if g.elapsed < float(e.next_ability):
		return false
	var living = g.heroes.filter(func(h): return h.hp > 0 and h.summon == "")
	var target = {} if living.is_empty() else living[g.rng.randi_range(0,living.size()-1)]
	match family:
		1:
			var live = g.enemies.filter(func(a): return a.hp > 0 and ActorFields.read_field(a,"kind","") == "decoy" and ActorFields.read_field(a,"owner",-1) == e.uid).size()
			for i in range(mini(2,maxi(0,4-live))):
				var child = g._spawn_generated(e,{"hp":3,"damage":0,"speed":0,"attackPeriod":1},"decoy",Vector2(-0.9 if i == 0 else 0.9,0.6))
				child.expires = g.elapsed+6.0
			e.next_ability = g.elapsed+10.0
		2:
			for a in g.enemies:
				if a != e and a.hp > 0 and not a.boss and not a.elite and not a.generated and Vector2(a.p).distance_to(e.p) <= 2.4:
					a.hp = minf(float(a.max_hp),float(a.hp)+3.0*g._signature_scale())
			e.next_ability = g.elapsed+6.0
		5:
			if not target.is_empty():
				g.enemy_zones.append({"p":target.p,"radius":1.25,"expires":g.elapsed+4.0,"dps":g._signature_scale()})
			e.next_ability = g.elapsed+9.0
		6:
			if not target.is_empty():
				target.control_until = g.elapsed+3.0
				target.control_angle = g.rng.randf()*TAU
			e.next_ability = g.elapsed+11.0
		9:
			if not target.is_empty():
				e.p = Vector2(target.p)+Vector2(0.8,0.5)
				g._hit_hero(target,float(e.damage)+7.0*g._signature_scale())
			e.next_ability = g.elapsed+9.0
		10:
			if float(ActorFields.read_field(e,"teleport_at",0.0)) == 0:
				e.teleport_at = g.elapsed+0.8
				e.teleport_hero = ActorFields.read_field(target,"uid",-1)
			elif g.elapsed >= float(e.teleport_at):
				for h in living:
					if h.uid == e.teleport_hero:
						var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE
						h.p = Vector2(g.rng.randf_range(-half.x,half.x),g.rng.randf_range(-half.y,half.y))
						if Vector2(h.p).length() < 2.0:
							h.p = Vector2(2.0,0.0)
						if g.hero_index_active:
							g.hero_index.moved(h)
				e.teleport_at = 0.0
				e.next_ability = g.elapsed+10.0
		_:
			e.next_ability = INF
	return false

