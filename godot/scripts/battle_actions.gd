extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const ActorFields = preload("res://core/entities/actor_state.gd")
# Port of battle-actions.js audit-v1.20.2; simulation time only.
const SPELLS = {
	"lightning":{"id":"O-SP01","radius":1.25,"amount":12.0,"cooldown":25.0,"duration":0.0,"upgrade":"O-SP05","color":"#b8dfff"},
	"healing":{"id":"O-SP02","radius":2.0,"amount":2.0,"cooldown":30.0,"duration":5.0,"upgrade":"O-SP06","color":"#a8efbc"},
	"frost":{"id":"O-SP03","radius":2.0,"amount":0.35,"cooldown":30.0,"duration":5.0,"upgrade":"O-SP07","color":"#9de3ff"},
	"ember":{"id":"O-SP04","radius":2.0,"amount":1.5,"cooldown":35.0,"duration":5.0,"upgrade":"O-SP09","color":"#ffad73"}
}
var ready_at: Dictionary = {}
var zones: Array = []
var echoes: Array = []
var armed = ""
var casts = 0
var serial = 0
var removed_classes: Array = []

func reset():
	ready_at.clear()
	zones.clear()
	echoes.clear()
	armed = ""
	casts = 0
	serial = 0
	removed_classes.clear()

func release(g,h):
	var c: Dictionary = ActorFields.read_field(h,"capture",{})
	var e = g._enemy_by_uid(int(c.get("captor",-2)))
	if not e.is_empty() and e.capturing == c.get("id",-2):
		e.capturing = 0
		e.cd = maxf(float(e.cd),0.65)

func down(g,h,source = {}) -> bool:
	var combat: CombatState = g.combat_state
	if h.hp > 0 or h.summon != "" or not ActorFields.read_field(h,"capture",{}).is_empty() or g.mode != "battle":
		return false
	serial += 1
	var captor = -1
	if not source.is_empty() and source in combat.enemies and source.hp > 0 and not source.boss and not ActorFields.read_field(source,"elite",false) and not ActorFields.read_field(source,"generated",false) and int(ActorFields.read_field(source,"capturing",0)) == 0:
		captor = int(source.uid)
		source.capturing = serial
	var count = int(ActorFields.read_field(h,"rescues",0))
	h.capture = {"id":serial,"captor":captor,"expires":combat.elapsed+5.0,"progress":0.0,"required":(5 if g._owns("D-T3-3") else 10) if count == 0 else (20 if count == 1 else 0),"decay_at":combat.elapsed+0.5}
	h.target_uid = -1
	h.shield = 0.0
	g._beam(h,{},0.0)
	g.last_message = str(h.base.name)+" captured — tap to rescue."
	return true

func remove(g,h):
	release(g,h)
	h.capture = {}
	h.hp = 0.0
	if not h.base.id in removed_classes:
		removed_classes.append(h.base.id)

func rescue(g,h) -> bool:
	var combat: CombatState = g.combat_state
	var c: Dictionary = ActorFields.read_field(h,"capture",{})
	if c.is_empty() or int(c.required) == 0 or combat.elapsed >= float(c.expires):
		return false
	release(g,h)
	h.capture = {}
	h.rescues = int(ActorFields.read_field(h,"rescues",0))+1
	h.hp = 1.0
	h.rescue_until = combat.elapsed+1.0
	h.cd = maxf(float(h.cd),0.2)
	g.last_message = str(h.base.name)+" rescued at 1 HP."
	return true

func decay(h,now: float):
	var c: Dictionary = h.capture
	if now > float(c.decay_at):
		c.progress = maxf(0.0,float(c.progress)-(now-float(c.decay_at))*0.5)
		c.decay_at = now

func press(g,h) -> bool:
	var combat: CombatState = g.combat_state
	if g.mode != "battle" or g.paused or ActorFields.read_field(h,"capture",{}).is_empty():
		return false
	var c: Dictionary = h.capture
	if combat.elapsed >= float(c.expires):
		remove(g,h)
	elif int(c.required) > 0:
		decay(h,combat.elapsed)
		c.progress += 1.0
		c.decay_at = combat.elapsed+0.5
		if c.progress >= c.required:
			rescue(g,h)
	return true

func capture_tick(g):
	var combat: CombatState = g.combat_state
	for h in combat.heroes:
		var c: Dictionary = ActorFields.read_field(h,"capture",{})
		if c.is_empty():
			continue
		if combat.elapsed >= float(c.expires):
			remove(g,h)
		elif int(c.captor) != -1 and not combat.enemies.any(func(e): return ActorFields.read_field(e,"uid",-2) == c.captor and e.hp > 0):
			if int(c.required) > 0:
				rescue(g,h)
			else:
				remove(g,h)
		else:
			decay(h,combat.elapsed)

func known(g,k: String) -> bool:
	return SPELLS.has(k) and g._owns(SPELLS[k].id)

func loadout(g) -> Array:
	var result: Array = []
	for k in g.spell_loadout:
		if known(g,k) and not k in result:
			result.append(k)
		if result.size() >= (2 if g._owns("O-SP11") else 1):
			break
	return result

func values(g,k: String) -> Dictionary:
	var s: Dictionary = SPELLS[k]
	return {"radius":float(s.radius)*(1.25 if g._owns("O-SP10") else 1.0),"amount":float(s.amount)*(1.0 if k == "frost" else 1.0+(0.5 if g._owns(s.upgrade) else 0.0)+(0.25 if g._owns("O-SP12") else 0.0)),"duration":float(s.duration)*(1.5 if k == "frost" and g._owns(s.upgrade) else 1.0),"cooldown":float(s.cooldown)*(0.8 if g._owns("O-SP08") else 1.0)}

func ready(g,k: String) -> bool:
	var combat: CombatState = g.combat_state
	return k in loadout(g) and float(ready_at.get(k,0.0)) <= combat.elapsed+0.000001

func arm(g,k: String) -> bool:
	if g.mode != "battle" or g.paused or not ready(g,k):
		return false
	armed = "" if armed == k else k
	return true

func apply(g,k: String,p: Vector2,v: Dictionary,potency: float):
	var combat: CombatState = g.combat_state
	if k == "lightning":
		if not g.simulation_mode:
			g.visual_event.emit("lightning",p,{"radius":v.radius})
		for e in g._nearby(p,float(v.radius)):
			g._damage(e,float(v.amount)*potency,"")
	else:
		zones.append({"key":k,"p":p,"radius":v.radius,"amount":float(v.amount)*potency,"start":combat.elapsed,"end":combat.elapsed+float(v.duration)})

func cast(g,p: Vector2) -> bool:
	var combat: CombatState = g.combat_state
	if g.mode != "battle" or g.paused or armed == "" or not ready(g,armed) or not p.is_finite() or not g.FIELD.has_point(g._screen(p)):
		return false
	var k = armed
	armed = ""
	var v = values(g,k)
	ready_at[k] = combat.elapsed+float(v.cooldown)
	casts += 1
	apply(g,k,p,v,1.0)
	if g._owns("O-SP13") and casts%3 == 0:
		echoes.append({"key":k,"p":p,"v":v,"at":combat.elapsed+(0.5 if k == "lightning" else float(v.duration))})
	return true

func pointer(g,p: Vector2) -> bool:
	var combat: CombatState = g.combat_state
	var nearest = {}
	var distance = 0.85
	for h in combat.heroes:
		var d = Vector2(h.p).distance_to(p)
		if not ActorFields.read_field(h,"capture",{}).is_empty() and d <= distance:
			nearest = h
			distance = d
	if not nearest.is_empty():
		return press(g,nearest)
	return cast(g,p) if armed != "" else false

func tick(g,delta: float):
	var combat: CombatState = g.combat_state
	if g.mode != "battle" or g.paused:
		return
	capture_tick(g)
	var start = float(combat.elapsed)-delta
	if not zones.is_empty():
		_step_zones(g,combat,start)
	for z in echoes.duplicate():
		if float(z.at) <= combat.elapsed+0.000001:
			apply(g,z.key,z.p,z.v,0.5)
			echoes.erase(z)

func _step_zones(g,combat: CombatState,start: float) -> void:
	for h in combat.heroes:
		if h.hp <= 0 or h.summon != "":
			continue
		var amount = 0.0
		for z in zones:
			if z.key == "healing" and Vector2(h.p).distance_to(z.p) <= float(z.radius):
				amount = maxf(amount,float(z.amount)*maxf(0.0,minf(float(z.end),combat.elapsed)-maxf(float(z.start),start)))
		g._heal(h,amount)
	for e in combat.enemies:
		if e.hp <= 0:
			continue
		var amount = 0.0
		for z in zones:
			if z.key == "ember" and Vector2(e.p).distance_to(z.p) <= float(z.radius):
				amount = maxf(amount,float(z.amount)*maxf(0.0,minf(float(z.end),combat.elapsed)-maxf(float(z.start),start)))
		g._damage(e,amount,"")
	zones = zones.filter(func(z): return float(z.end) > combat.elapsed+0.000001)

func slow(g,p: Vector2) -> float:
	var combat: CombatState = g.combat_state
	var factor = 1.0
	for z in zones:
		if z.key == "frost" and float(z.end) > combat.elapsed and p.distance_to(z.p) <= float(z.radius):
			factor = minf(factor,1.0-float(z.amount))
	return factor
