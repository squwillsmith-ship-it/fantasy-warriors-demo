extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
# Baseline campaign signatures ported from audit-v1.20.2 boss-abilities.js.
const RULES = {
	2:{"cooldown":10.0,"duration":2.0,"count":2},
	3:{"cooldown":9.0,"warning":1.2,"radius":2.8,"damage":14.0},
	4:{"cooldown":9.0,"range":2.0,"damage":[12.0,8.0,5.0]},
	5:{"cooldown":10.0,"warning":1.0,"range":4.5,"angle":80.0,"damage":13.0,"burn":1.0,"burn_duration":3.0},
	6:{"cooldown":12.0,"hero_damage":3.0,"tower_damage":2.0,"speed":6.0},
	7:{"cooldown":10.0,"count":3,"duration":3.0,"dps":2.0,"heal":0.5},
	8:{"cooldown":12.0,"count":4,"cap":10},
	9:{"cooldown":11.0,"count":3,"duration":5.0,"share":0.3}
}
const PHASES = [{"cooldown":8.0,"warning":1.0,"radius":1.6,"damage":8.0},{"cooldown":6.0,"warning":0.9,"radius":2.3,"damage":11.0},{"cooldown":4.5,"warning":0.8,"radius":3.0,"damage":14.0}]
var burns: Array = []
var drains: Array = []
var pulses: Array = []

func reset():
	burns.clear()
	drains.clear()
	pulses.clear()

func rule(e) -> Dictionary:
	return PHASES[int(ActorFields.read_field(e,"phase",1))-1] if int(e.stage) == 10 else RULES.get(int(e.stage),{})

func init(g, e):
	var combat: CombatState = g.combat_state
	var r = rule(e)
	e.signature = {}
	e.next_signature = combat.elapsed+float(r.cooldown) if not r.is_empty() else INF

func active(g) -> Array:
	var combat: CombatState = g.combat_state
	return combat.heroes.filter(func(h): return h.hp > 0)

func nearest(g,p: Vector2) -> Array:
	var result = active(g)
	result.sort_custom(func(a,b): return p.distance_squared_to(a.p) < p.distance_squared_to(b.p))
	return result

func step(g,e) -> bool:
	var combat: CombatState = g.combat_state
	var r = rule(e)
	if r.is_empty():
		return false
	var now = float(combat.elapsed)
	var sig: Dictionary = e.signature
	var scale = g._signature_scale()
	if not sig.is_empty():
		if now+0.000001 >= float(sig.at):
			for h in active(g):
				var offset = Vector2(h.p)-Vector2(sig.p)
				if sig.type == "cone":
					if offset.length() <= float(r.range) and (offset.is_zero_approx() or Vector2(sig.direction).dot(offset.normalized()) >= cos(deg_to_rad(float(r.angle)*0.5))):
						g._hit_hero(h,float(r.damage)*scale)
						if h.hp > 0:
							burns.append({"hero":h,"end":now+float(r.burn_duration),"dps":float(r.burn)*scale})
				elif offset.length() <= float(r.radius):
					g._hit_hero(h,float(r.damage)*scale)
			e.signature = {}
			e.next_signature = now+float(r.cooldown)
		return true
	if now+0.000001 < float(e.next_signature):
		return false
	e.next_signature = now+float(r.cooldown)
	var targets = nearest(g,e.p)
	match int(e.stage):
		2:
			for i in range(mini(2,targets.size())):
				var h = targets[i]
				h.root_until = now+float(r.duration)
				g._beam(h,{},0.0)
		3:
			e.signature = {"type":"circle","p":e.p,"radius":r.radius,"at":now+float(r.warning)}
			return true
		4:
			var used: Array = []
			var previous = Vector2(e.p)
			for i in range(r.damage.size()):
				var next = {}
				for h in nearest(g,previous):
					if not h.uid in used and (i == 0 or previous.distance_to(h.p) <= float(r.range)):
						next = h
						break
				if next.is_empty():
					break
				used.append(next.uid)
				previous = next.p
				g._hit_hero(next,float(r.damage[i])*scale)
		5:
			if not targets.is_empty():
				e.signature = {"type":"cone","p":e.p,"direction":(Vector2(targets[0].p)-Vector2(e.p)).normalized(),"radius":r.range,"at":now+float(r.warning)}
				return true
		6:
			pulses.append({"p":e.p,"radius":0.0,"max_radius":g.FIELD.size.length()/g.SCALE+Vector2(e.p).length(),"speed":r.speed,"hero_damage":float(r.hero_damage)*scale,"tower_damage":float(r.tower_damage)*scale,"hits":[],"tower_hit":false})
		7:
			for i in range(mini(3,targets.size())):
				drains.append({"owner":e,"hero":targets[i],"end":now+float(r.duration),"dps":float(r.dps)*scale,"heal":r.heal})
		8:
			var live = combat.enemies.filter(func(a): return a.hp > 0 and ActorFields.read_field(a,"kind","") == "lich-skeleton" and ActorFields.read_field(a,"owner",-1) == e.uid).size()
			var count = mini(int(r.count),maxi(0,int(r.cap)-live))
			for i in range(count):
				g._spawn_generated(e,{"hp":8,"damage":2,"speed":1.1,"attackPeriod":1},"lich-skeleton",Vector2.from_angle(TAU*i/count)*1.2)
		9:
			for i in range(mini(3,targets.size())):
				targets[i].covenant_owner = e.uid
				targets[i].covenant_until = now+float(r.duration)
		10:
			if not targets.is_empty():
				e.signature = {"type":"circle","p":targets[0].p,"radius":r.radius,"at":now+float(r.warning)}
				return true
	return false

func tick(g,delta: float):
	var combat: CombatState = g.combat_state
	var now = float(combat.elapsed)
	for b in burns:
		var duration = clampf(float(b.end)-(now-delta),0.0,delta)
		if duration > 0:
			g._hit_hero(b.hero,float(b.dps)*duration)
	burns = burns.filter(func(b): return float(b.end) > now and b.hero.hp > 0)
	for d in drains:
		var duration = clampf(float(d.end)-(now-delta),0.0,delta)
		if d.owner.hp > 0 and d.hero.hp > 0 and duration > 0:
			var before = float(d.hero.hp)
			g._hit_hero(d.hero,float(d.dps)*duration)
			d.owner.hp = minf(float(d.owner.max_hp),float(d.owner.hp)+maxf(0.0,before-float(d.hero.hp))*float(d.heal))
	drains = drains.filter(func(d): return float(d.end) > now and d.owner.hp > 0)
	for p in pulses:
		p.radius = minf(float(p.max_radius),float(p.radius)+float(p.speed)*delta)
		for h in active(g):
			if not h.uid in p.hits and Vector2(h.p).distance_to(p.p) <= float(p.radius):
				p.hits.append(h.uid)
				g._hit_hero(h,float(p.hero_damage))
		if not p.tower_hit and Vector2(p.p).length() <= float(p.radius):
			p.tower_hit = true
			g._tower_hit(float(p.tower_damage))
	pulses = pulses.filter(func(p): return float(p.radius) < float(p.max_radius))

func die(g,e):
	var combat: CombatState = g.combat_state
	if int(e.stage) == 8:
		for a in combat.enemies:
			if ActorFields.read_field(a,"kind","") == "lich-skeleton" and ActorFields.read_field(a,"owner",-1) == e.uid:
				a.hp = 0.0
				a.expired = true
	drains = drains.filter(func(d): return d.owner.uid != e.uid)
	for h in combat.heroes:
		if ActorFields.read_field(h,"covenant_owner",-1) == e.uid:
			h.covenant_until = 0.0

func share(g,h,actual: float):
	var combat: CombatState = g.combat_state
	var owner = int(ActorFields.read_field(h,"covenant_owner",-1))
	if actual <= 0 or float(ActorFields.read_field(h,"covenant_until",0.0)) <= combat.elapsed:
		return
	var boss = g._enemy_by_uid(owner)
	if boss.is_empty() or boss.hp <= 0:
		return
	for a in active(g):
		if a.uid != h.uid and int(ActorFields.read_field(a,"covenant_owner",-1)) == owner and float(ActorFields.read_field(a,"covenant_until",0.0)) > combat.elapsed:
			g._hit_hero(a,actual*0.3,true)
