extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ProjectileState = preload("res://core/entities/projectile_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
# Scene-independent projectile system. The world owns authoritative state.

static func _fire_tower(g):
	var combat: CombatState = g.combat_state
	var t = g._tower_tuning()
	combat.tower_cycles += 1
	var damage = float(t.damage)*(2.0 if t.overload and combat.tower_cycles%5 == 0 else 1.0)
	var direction = combat.aim.normalized()
	var offsets = [0.0,0.22] if float(t.twin) > 0 else [0.0]
	for offset in offsets:
		combat.shots.append(ProjectileState.new(direction*0.95+direction.orthogonal()*float(offset),direction*float(g.balance.towerFire.projectileSpeed),damage*(1.0 if offset == 0.0 else float(t.twin)),int(t.pierce)+1,float(t.splash)))

static func _step_tower(g, delta: float):
	var combat: CombatState = g.combat_state
	combat.shot_clock -= delta
	while combat.shot_clock <= 0.0:
		g._fire_tower()
		combat.shot_clock += float(g._tower_tuning().cooldown)
	for shot in combat.shots.duplicate():
		var origin = Vector2(shot.p)
		var next = origin+Vector2(shot.v)*delta
		var segment = next-origin
		var chosen = {}
		var nearest = INF
		var margin = float(g.balance.towerFire.projectileRadius)+0.75
		var bounds = Rect2(origin,Vector2.ZERO).expand(next).grow(margin)
		var candidates = combat.enemy_index.query_reuse(bounds) if combat.enemy_index_active else combat.enemies
		var segment_sq = maxf(0.000001,segment.length_squared())
		for e in candidates:
			if e.hp <= 0 or int(ActorFields.read_field(e,"uid",-1)) in shot.hits:
				continue
			var fraction = clampf((Vector2(e.p)-origin).dot(segment)/segment_sq,0.0,1.0)
			var radius = 0.75 if e.boss else (0.48 if ActorFields.read_field(e,"elite",false) else 0.35)
			if Vector2(e.p).distance_to(origin+segment*fraction) <= float(g.balance.towerFire.projectileRadius)+radius and fraction < nearest:
				nearest = fraction
				chosen = e
		if not chosen.is_empty():
			shot.hits.append(chosen.uid)
			g._damage(chosen,float(shot.damage),"")
			if float(shot.splash) > 0:
				for e in g._nearby(chosen.p,0.9):
					if e.uid != chosen.uid and not e.uid in shot.splash_hits:
						shot.splash_hits.append(e.uid)
						g._damage(e,float(shot.damage)*float(shot.splash),"")
			shot.remaining -= 1
			# Retain the untraversed segment for the next piercing step.
			shot.p = origin+segment*nearest
		else:
			shot.p = next
		if int(shot.remaining) <= 0 or not g.FIELD.grow(g.SCALE).has_point(g._screen(shot.p)):
			combat.shots.erase(shot)

