extends RefCounted
# Browser v1.20.1 movement contract, in world units.
const Actor = preload("res://core/entities/actor_state.gd")
const Hero = preload("res://core/entities/hero_state.gd")
const Enemy = preload("res://core/entities/enemy_state.gd")
const CELL: float = 1.6

static func near_tower(p: Vector2,radius: float) -> bool:
	var d = (p.abs()-Vector2.ONE).max(Vector2.ZERO)
	return d.length_squared() < (radius+0.025)*(radius+0.025)

static func legal(p: Vector2,radius: float,half: Vector2) -> bool:
	return absf(p.x)<half.x-0.3 and absf(p.y)<half.y-0.3 and not near_tower(p,radius)

static func safe_goal(p: Vector2,block: float) -> Vector2:
	if absf(p.x)>=block or absf(p.y)>=block:
		return p
	var edge = block+0.04
	return Vector2(edge if p.x>=0 else -edge,p.y) if absf(p.x)>absf(p.y) else Vector2(p.x,edge if p.y>=0 else -edge)

static func segment_hits_tower(a: Vector2,b: Vector2,block: float) -> bool:
	var near_t: float = 0.0
	var far_t: float = 1.0
	for axis in range(2):
		var origin: float = a[axis]
		var delta: float = b[axis]-origin
		if absf(delta)<0.00000001:
			if origin<=-block or origin>=block:
				return false
			continue
		var lo: float = (-block-origin)/delta
		var hi: float = (block-origin)/delta
		near_t = maxf(near_t,minf(lo,hi))
		far_t = minf(far_t,maxf(lo,hi))
		if far_t<near_t:
			return false
	return near_t<far_t and far_t>0.0 and near_t<1.0

static func waypoint(a: Vector2,goal: Vector2,block: float) -> Vector2:
	var dest = safe_goal(goal,block)
	if absf(a.x)<block and absf(a.y)<block:
		return safe_goal(a,block)
	if not segment_hits_tower(a,dest,block):
		return dest
	var c = block+0.37
	var points: Array[Vector2] = [a,dest,Vector2(-c,-c),Vector2(c,-c),Vector2(c,c),Vector2(-c,c)]
	var distances: Array[float] = [0.0,INF,INF,INF,INF,INF]
	var previous: Array[int] = [-1,-1,-1,-1,-1,-1]
	var used: Array[bool] = [false,false,false,false,false,false]
	for i in range(6):
		var u: int = -1
		for j in range(6):
			if not used[j] and (u<0 or distances[j]<distances[u]):
				u = j
		if u<0 or is_inf(distances[u]) or u==1:
			break
		used[u] = true
		for v in range(1,6):
			if v==u or used[v] or segment_hits_tower(points[u],points[v],block):
				continue
			var next = distances[u]+points[u].distance_to(points[v])
			if next<distances[v]:
				distances[v] = next
				previous[v] = u
	if is_inf(distances[1]):
		return a
	var at = 1
	while previous[at]>0:
		at = previous[at]
	return points[at]

static func steer(g,a: Actor,goal: Vector2,dt: float,speed: float) -> void:
	var half: Vector2 = g.FIELD.size/g.SCALE/2.0
	var block = maxf(1.36,1.0+a.radius+0.045)
	# Generated summons/teleports can land within the solid footprint. Recover
	# at the nearest safe edge rather than leaving the actor unable to exit.
	if near_tower(a.p,a.radius):
		var escape = safe_goal(a.p,block)
		if a is Hero:
			g._move_hero(a,escape)
		else:
			g._move_enemy(a,escape)
	var wp = waypoint(a.p,goal,block)
	var offset = wp-a.p
	var d = offset.length()
	if d<0.04:
		a.velocity *= maxf(0.0,1.0-dt*10.0)
		return
	var wanted = offset/d*minf(speed,sqrt(d*8.5))
	a.velocity = a.velocity.lerp(wanted,minf(1.0,dt*float(g.balance.combat.steerResponsiveness)))
	var p = a.p+a.velocity*dt
	if legal(p,a.radius,half):
		if a is Hero:
			g._move_hero(a,p)
		else:
			g._move_enemy(a,p)
	else:
		a.velocity *= 0.15

static func deploy_position(g,id: String) -> Vector2:
	var half: Vector2 = g.FIELD.size/g.SCALE/2.0
	var radius: float = 0.45 if id in ["dragonkin","paladin","barbarian"] else 0.35
	var min_r: float = float(g.balance.spawn.heroSpawnRadiusMin)
	var max_r: float = min_r*float(g.balance.spawn.heroSpawnRadiusMultiplier)
	var separation: float = float(g.balance.spawn.heroSpawnSeparation)
	var best = Vector2(min_r,0)
	var best_nearest: float = -1.0
	for attempt in range(80):
		var angle: float = g.rng.randf()*TAU
		var distance: float = sqrt(min_r*min_r+g.rng.randf()*(max_r*max_r-min_r*min_r))
		var p = Vector2.from_angle(angle)*distance
		if absf(p.x)>=half.x-radius-0.2 or absf(p.y)>=half.y-radius-0.2 or near_tower(p,radius):
			continue
		var nearest: float = INF
		for h in g.heroes:
			if h.hp>0:
				nearest = minf(nearest,p.distance_to(h.p))
		if nearest>best_nearest:
			best = p
			best_nearest = nearest
		if nearest>=separation:
			return p
	return best

static func patrol(g,h: Hero,dt: float) -> void:
	var half: Vector2 = g.FIELD.size/g.SCALE/2.0
	if not h.patrol_active:
		h.patrol_active = true
		h.patrol_center = h.p
		h.patrol_phase = fmod(h.uid*2.399963229728653,TAU)
		h.patrol_has_goal = false
	if not h.patrol_has_goal or h.p.distance_to(h.patrol_goal)<0.16 or not legal(h.patrol_goal,h.radius,half):
		h.patrol_has_goal = false
		for i in range(12):
			h.patrol_phase += PI*0.62
			var p = h.patrol_center+Vector2.from_angle(h.patrol_phase)*(0.85+(h.uid%3)*0.15)
			if legal(p,h.radius,half) and not segment_hits_tower(h.p,p,maxf(1.36,1.0+h.radius+0.045)):
				h.patrol_goal = p
				h.patrol_has_goal = true
				break
	if h.patrol_has_goal:
		steer(g,h,h.patrol_goal,dt,float(h.base.walk)*0.38)
	else:
		h.velocity *= maxf(0.0,1.0-dt*10.0)

static func hero_goal(g,h: Hero,e: Enemy,reach: float) -> Vector2:
	var gap = minf(reach-0.025,maxf(h.radius+e.radius+0.06,reach-0.15))
	var half: Vector2 = g.FIELD.size/g.SCALE/2.0-Vector2(0.31,0.31)
	return safe_goal((e.p+(h.p-e.p).normalized()*gap).clamp(-half,half),maxf(1.36,1.0+h.radius+0.045))

static func tower_approach(e: Enemy) -> Vector2:
	if e.approach_axis<0:
		e.approach_axis = 0 if absf(e.p.x)>absf(e.p.y) else 1
		e.approach_sign = -1.0 if e.p[e.approach_axis]<0 else 1.0
	var lane = clampf(float(((e.uid+1)*7)%11-5)*0.13,-0.79,0.79)
	return Vector2(e.approach_sign*1.72,lane) if e.approach_axis==0 else Vector2(lane,e.approach_sign*1.72)

static func can_push(a: Actor,now: float) -> bool:
	if a is Hero:
		return a.root_until<=now
	var e: Enemy = a
	return e.capturing==0 and not (e.elite and e.stage==8) and e.signature.is_empty()

static func separate(g,heroes: Array,enemies: Array,now: float) -> void:
	# Small-cell broadphase. Stable iteration and one visit per pair.
	var units: Array[Actor] = []
	var grid: Dictionary = {}
	var half: Vector2 = g.FIELD.size/g.SCALE/2.0
	var space: float = float(g.balance.combat.personalSpace)
	for group in [heroes,enemies]:
		for item in group:
			var a: Actor = item
			if a.hp<=0:
				continue
			units.append(a)
			var k = Vector2i(floori(a.p.x/CELL),floori(a.p.y/CELL))
			if not grid.has(k):
				grid[k] = []
			grid[k].append(a)
	for item in units:
		var a: Actor = item
		var cell = Vector2i(floori(a.p.x/CELL),floori(a.p.y/CELL))
		var movable = can_push(a,now)
		for y in range(-1,2):
			for x in range(-1,2):
				var bucket = grid.get(cell+Vector2i(x,y))
				if bucket==null:
					continue
				for candidate in bucket:
					var b: Actor = candidate
					if b.uid<=a.uid:
						continue
					var d = b.p-a.p
					var desired = a.radius+b.radius+space
					var sq = d.length_squared()
					if sq>=desired*desired:
						continue
					var distance = sqrt(sq)
					var n = d/distance if distance>0.001 else Vector2.from_angle(deg_to_rad(float((a.uid*37+b.uid*53)%360)))
					var push = minf(0.23,(desired-distance)*0.53)
					var weight_a = 0.34 if a is Enemy and a.boss else 1.0
					var weight_b = 0.34 if b is Enemy and b.boss else 1.0
					var ap = a.p-n*push*weight_a/(weight_a+weight_b)*2.0
					var bp = b.p+n*push*weight_b/(weight_a+weight_b)*2.0
					if movable and legal(ap,a.radius,half):
						a.p = ap
					if can_push(b,now) and legal(bp,b.radius,half):
						b.p = bp
