extends RefCounted
const CombatState = preload("res://core/state/combat_state.gd")
const BEHAVIORS = {
	"knight":preload("res://combat/heroes/knight.gd"),
	"archer":preload("res://combat/heroes/archer.gd"),
	"mage":preload("res://combat/heroes/mage.gd"),
	"hunter":preload("res://combat/heroes/hunter.gd"),
	"barbarian":preload("res://combat/heroes/barbarian.gd"),
	"rogue":preload("res://combat/heroes/rogue.gd"),
	"paladin":preload("res://combat/heroes/paladin.gd"),
	"nun":preload("res://combat/heroes/nun.gd"),
	"priest":preload("res://combat/heroes/priest.gd"),
	"shaman":preload("res://combat/heroes/shaman.gd"),
	"druid":preload("res://combat/heroes/druid.gd"),
	"warlock":preload("res://combat/heroes/warlock.gd"),
	"beastmaster":preload("res://combat/heroes/beastmaster.gd"),
	"dragonkin":preload("res://combat/heroes/dragonkin.gd")
}
const ActorFields = preload("res://core/entities/actor_state.gd")
# v1.21 approved redesign: new IDs, no aliases to retired audit hero upgrades.
const CODES = {"knight":"K","archer":"A","mage":"MG","hunter":"H","barbarian":"B","rogue":"R","paladin":"P","nun":"N","priest":"PR","shaman":"S","druid":"D","warlock":"W","beastmaster":"BM","necromancer":"NE","dragonkin":"DR"}
# These are explicitly registered hooks; complex capstones not listed remain locked.
const HOOKS = {
	"knight":[3,4,8,10,13,14,15,16,17,20,21,23,24],
	"archer":[6,7,12,16,17,18,20,22,23,24],
	"mage":[6,7,8,9,16,17,19,20,21,23,24],
	"hunter":[11,12,15,16,20,23,24],
	"barbarian":[6,7,8,12,13,14,16,18,20,22,23,24],
	"rogue":[6,7,8,12,14,16,18,19,20,21,23,24],
	"paladin":[6,7,8,12,13,14,16,19,20,21,22,23,24],
	"nun":[11,12,16,19,20,22,23,24],
	"priest":[11,12,16,18,19,20,23,24],
	"shaman":[6,7,12,13,14,16,17,19,20,21,23,24],
	"druid":[5,6,10,11,12,14,15,16,19,20,21,22,23,24],
	"warlock":[6,7,8,11,12,13,15,16,17,18,20,22,23,24],
	"beastmaster":[11,12,15,16,19,20,22,23,24],
	"necromancer":[12,16,19,20,23,24],
	"dragonkin":[9,10,11,13,14,16,18,20,22,23,24]
}
var clouds: Array = []
var eggs: Array = []
func reset():
	clouds.clear()
	eggs.clear()

func start_eggs(g):
	var combat: CombatState = g.combat_state
	if not has(g,"dragonkin",24):
		return
	for h in combat.heroes:
		if h.base.id=="dragonkin" and h.summon=="":
			var p = Vector2.from_angle(eggs.size()*1.7)*1.8
			eggs.append({"p":p,"owner":h.uid,"base":h.base.duplicate(true),"hatch":combat.elapsed+30.0})

func has(g,id: String,n: int) -> bool:
	return g.progression.has_rank(g,id,n)

func count(g,id: String,ranks: Array) -> int:
	var total = 0
	for n in ranks:
		total += int(has(g,id,n))
	return total

func crit(g) -> bool:
	return has(g,"archer",6) and g.rng.randf() < 0.2+0.05*count(g,"archer",[7,17])

func poison(g,h,e):
	if has(g,"rogue",6):
		var cap = 6+2*count(g,"rogue",[8,14,18])
		g.early_upgrades.status(g,e,h,"poison",float(h.base.damage)*0.175*(1.0+0.25*count(g,"rogue",[7,12,19])),6,cap)

func mark(g,h,e,spec: Dictionary):
	var combat: CombatState = g.combat_state
	var marks: Array = ActorFields.read_field(e,"bounty_marks",[])
	marks = marks.filter(func(m): return m.owner != h.uid and m.until > combat.elapsed)
	marks.append({"owner":h.uid,"until":combat.elapsed+float(spec.markDuration),"slow":float(spec.markSlow),"amp":float(spec.markAmplification)})
	e.bounty_marks = marks

func marked(g,e,uid: int = -1) -> bool:
	var combat: CombatState = g.combat_state
	return ActorFields.read_field(e,"bounty_marks",[]).any(func(m): return m.until > combat.elapsed and (uid < 0 or m.owner == uid))

func mark_value(g,e,field: String) -> float:
	var combat: CombatState = g.combat_state
	var value = 0.0
	for m in e.bounty_marks:
		if m.until > combat.elapsed:
			value = maxf(value,float(m[field]))
	return value

func bounty_cap(g) -> int:
	return 4 if has(g,"hunter",23) else (3 if has(g,"hunter",15) else (2 if has(g,"hunter",11) else 0))

func dogs(g,h) -> Array:
	var combat: CombatState = g.combat_state
	return combat.heroes.filter(func(a): return a.hp > 0 and a.summon == "hound" and ActorFields.read_field(a,"owner",-1) == h.uid)

func incoming(g,h,amount: float,source) -> float:
	var combat: CombatState = g.combat_state
	var id = str(h.base.id)
	if h.summon!="":
		return amount
	if id == "knight" and has(g,id,4) and g.rng.randf() < 0.25+0.1*count(g,id,[8,15]):
		amount *= 0.35 if has(g,id,13) else 0.5
		if has(g,id,10) and not source.is_empty() and source.hp > 0 and source in combat.enemies and g.early_upgrades.cooldown(g,h,"last_counter",1):
			g._damage(source,float(h.base.damage)*(0.75 if has(g,id,17) else 0.5),id,h.uid,"derived")
	if id == "barbarian" and h.frenzy_until > combat.elapsed and has(g,id,16):
		amount *= 0.75
	if id == "druid" and h.bear_until > combat.elapsed:
		amount *= 0.6 if has(g,id,19) else (0.8 if has(g,id,12) else 0.85)
	if id == "dragonkin":
		amount *= 0.8 if has(g,id,13) else (0.9 if has(g,id,9) else 1.0)
	if id == "beastmaster" and has(g,id,19):
		amount *= 1.0-minf(0.25,dogs(g,h).size()*0.05)
	if h.blessing_until > combat.elapsed and has(g,"priest",16):
		amount *= 0.85
	return amount

func bash(g,h,spec: Dictionary):
	var combat: CombatState = g.combat_state
	for e in g._nearby(h.p,float(spec.bashRadius)):
		e.stun = minf(0.5,float(spec.bashStunSeconds)) if e.boss else float(spec.bashStunSeconds)
		if has(g,"knight",21):
			e.bash_until = combat.elapsed+float(e.stun)
		if has(g,"knight",3):
			g._damage(e,float(h.base.damage)*(0.75 if has(g,"knight",14) else 0.5),"knight",h.uid)
	if has(g,"knight",16):
		var amount = float(h.base.hp)*(0.25 if has(g,"knight",23) else 0.15)
		if h.shield_until<=combat.elapsed or amount>=float(h.shield):
			g.early_upgrades.shield(g,h,amount,4)
			h.bash_shield = true

func shield_broken(g,h):
	var combat: CombatState = g.combat_state
	if ActorFields.read_field(h,"bash_shield",false):
		h.bash_shield = false
		if has(g,"knight",20):
			for e in g._nearby(h.p,1.25):
				g._damage(e,float(h.base.damage),"knight",h.uid,"derived")
	var owner = g.early_upgrades.actor(g,int(ActorFields.read_field(h,"aegis_owner",-1)))
	h.aegis_owner = -1
	if owner.is_empty():
		return
	if has(g,"paladin",19):
		g._heal(owner,float(owner.base.hp)*0.03)
	if has(g,"paladin",20):
		h.aegis_guard_until = combat.elapsed+3.0
	if has(g,"paladin",23):
		for e in g._nearby(h.p,1.25):
			g._damage(e,float(owner.base.damage)*0.5,"paladin",owner.uid,"derived")

func after_hit(g,h,before: float,source):
	var combat: CombatState = g.combat_state
	var id = str(h.base.id)
	if id == "dragonkin" and h.summon=="" and h.hp < before:
		if has(g,id,10) and not source.is_empty() and source in combat.enemies and source.hp > 0:
			g.early_upgrades.status(g,source,h,"burn",float(h.base.damage)*(0.4 if has(g,id,14) else 0.2),3)
		if has(g,id,16) and h.hp > 0 and before >= float(h.base.hp)*0.25 and h.hp < float(h.base.hp)*0.25 and not ActorFields.read_field(h,"dragonheart",false):
			h.dragonheart = true
			g._heal(h,float(h.base.hp)*0.2)
			g.early_upgrades.charge(g,h,1)
	if h.hp > 0:
		return
	if h.summon=="" and id == "knight" and has(g,id,24) and not ActorFields.read_field(h,"final_stand",false):
		h.final_stand = true
		h.hp = 1.0
		h.charge = 0.0
		bash(g,h,g.progression.special(g,id))
	elif h.summon=="" and id == "druid" and h.bear_until <= combat.elapsed and has(g,id,24) and not ActorFields.read_field(h,"primal_instinct",false):
		h.primal_instinct = true
		h.hp = float(h.base.hp)*0.5
		h.charge = 0.0
		enter_bear(g,h,g.progression.special(g,id))
	elif h.summon == "undead" and not source.is_empty() and source in combat.enemies:
		var owner = g.early_upgrades.actor(g,int(h.owner))
		if has(g,"necromancer",20) and not owner.is_empty():
			for e in g._nearby(h.p,1.25):
				g._damage(e,float(h.base.damage)*1.5,"necromancer",owner.uid,"derived")
		if has(g,"necromancer",19) and not ActorFields.read_field(h,"resurrected",false) and g.rng.randf() < 0.25:
			h.resurrected = true
			h.hp = float(h.base.hp)*0.5

func enter_bear(g,h,spec: Dictionary):
	var combat: CombatState = g.combat_state
	h.bear_until = combat.elapsed+float(spec.bearFormDurationSeconds)
	h.bear_active = true
	h.bear_kills = 0
	h.bear_extra = 0.0

func basic(g,h,target,damage: float):
	var handler = BEHAVIORS.get(str(h.base.id))
	if handler!=null:
		handler.basic(self,g,h,target,damage)

func chain(g,h,target,spec: Dictionary,factor: float):
	var current = target
	var used: Array = []
	for i in range(int(spec.chainJumpCount)):
		if current.is_empty() or current.hp <= 0:
			break
		used.append(current)
		var origin = current.p
		var amount = float(spec.chainDamage)*maxf(0.4,1.0-0.2*i)*factor*(1.5 if has(g,"mage",20) and g.early_upgrades.burning(current) else 1.0)
		g._damage(current,amount,"mage",h.uid,"derived" if factor<1 else "direct")
		current = {}
		for e in g._nearby(origin,float(spec.chainJumpRange)):
			if not e in used:
				current = e
				break

func doom_mark(g,h,transferred: bool) -> Dictionary:
	var combat: CombatState = g.combat_state
	return {"owner":h.uid,"until":combat.elapsed+5.0*(1.0+0.25*count(g,"warlock",[6,15])),"damage":float(h.base.damage)*0.6*(1.0+0.25*count(g,"warlock",[7,13,22])),"transferred":transferred}

func special(g,h,target,spec: Dictionary) -> bool:
	var handler = BEHAVIORS.get(str(h.base.id))
	if handler==null:
		return false
	var third = (int(ActorFields.read_field(h,"casts",0))+1)%3 == 0
	return handler.special(self,g,h,target,spec,third)

func hit_totem(g,t: Dictionary,amount: float):
	if t.hp<=0 or amount<=0:
		return
	t.hp -= amount
	if t.hp<=0:
		var h = g.early_upgrades.actor(g,int(t.owner))
		if h.is_empty():
			return
		if has(g,"shaman",19):
			g._heal(h,float(h.base.hp)*0.15)
		if has(g,"shaman",20):
			for e in g._nearby(t.p,1.15):
				g._damage(e,float(h.base.damage)*1.5,"shaman",h.uid,"derived")

func tick(g,delta: float):
	var combat: CombatState = g.combat_state
	for egg in eggs:
		if egg.hatch<=combat.elapsed:
			var base: Dictionary = egg.base.duplicate(true)
			base.hp *= 0.25
			base.damage *= 0.5
			base.speed = 1.0
			base.range = 4.0
			base.name = "Young Dragon"
			var young = g._new_actor(base,egg.p)
			young.summon = "young_dragon"
			young.owner = egg.owner
			young.owner_hero = "dragonkin"
			young.expires = INF
			young.next_breath = combat.elapsed+10.0
			g._add_hero(young)
	if not eggs.is_empty():
		eggs = eggs.filter(func(e): return e.hatch>combat.elapsed)
	for h in combat.heroes:
		if h.hp>0 and h.summon=="young_dragon" and h.next_breath<=combat.elapsed:
			var target = g._nearest(h.p,combat.enemies,2.5)
			if not target.is_empty():
				var spec: Dictionary = g.progression.special(g,"dragonkin")
				var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
				var hits = 0
				for e in g._nearby(h.p,2.5):
					if hits>=int(ceil(float(spec.breathTargets)*0.5)):
						break
					if direction.dot((Vector2(e.p)-Vector2(h.p)).normalized())>=cos(deg_to_rad(float(spec.breathConeDegrees)*0.375)):
						var amount = float(spec.breathDamage)*0.5
						g._damage(e,amount,"dragonkin",int(h.owner),"summon_young_dragon")
						g.early_upgrades.status(g,e,h,"burn",amount*(0.5 if has(g,"dragonkin",18) else 0.25),4)
						hits += 1
				h.next_breath = combat.elapsed+10.0
	for c in clouds:
		if c.expires>combat.elapsed and c.next<=combat.elapsed:
			c.next += 1.0
			var h = g.early_upgrades.actor(g,int(c.owner))
			if not h.is_empty():
				for e in g._nearby(c.p,1.5):
					poison(g,h,e)
	if not clouds.is_empty():
		clouds = clouds.filter(func(c): return c.expires>combat.elapsed)
	for t in combat.totems:
		if t.hp>0 and t.expires>combat.elapsed and t.get("giant",false) and t.pulse<=combat.elapsed:
			t.pulse += 2.0
			var h = g.early_upgrades.actor(g,int(t.owner))
			if not h.is_empty():
				for e in g._nearby(t.p,1.15):
					e.weak_until = combat.elapsed+3.0
					e.weak_amount = 0.15+0.05*count(g,"shaman",[7,14])
					g._damage(e,float(h.base.damage)*0.5,"shaman",h.uid,"derived")
	for h in combat.heroes:
		if h.hp>0 and ActorFields.read_field(h,"bear_active",false) and h.bear_until<=combat.elapsed:
			h.bear_active = false
			if has(g,"druid",16):
				g._heal(h,float(h.base.hp)*0.2)
	sanctuary(g,delta)

func sanctuary(g,delta: float):
	var combat: CombatState = g.combat_state
	var spec: Dictionary = {}
	var heals: Dictionary = {}
	var damage: Dictionary = {}
	for h in combat.heroes:
		if h.hp<=0 or h.sanctuary_until<=combat.elapsed-delta:
			continue
		if spec.is_empty():
			spec = g.progression.special(g,"nun")
		var active = minf(delta,maxf(0.0,float(h.sanctuary_until)-(combat.elapsed-delta)))
		h.sanctuary_tick += active
		var ticks = int(floor((float(h.sanctuary_tick)+0.000001)/float(spec.sanctuaryTickIntervalSeconds)))
		if ticks>0:
			h.sanctuary_tick -= ticks*float(spec.sanctuaryTickIntervalSeconds)
			for a in g._allies_near(h.p,float(spec.sanctuaryRadius)):
				var amount = float(spec.sanctuaryHealPerSecond)*float(spec.sanctuaryTickIntervalSeconds)*ticks*(2.0 if has(g,"nun",20) and a.hp<float(a.base.hp)*0.25 else 1.0)
				heals[a.uid] = maxf(float(heals.get(a.uid,0)),amount)
		if has(g,"nun",23):
			for e in g._nearby(h.p,float(spec.sanctuaryRadius)):
				var amount = float(spec.sanctuaryHealPerSecond)*0.5*active
				var key = ActorFields.read_field(e,"uid",e.p)
				if not damage.has(key) or amount>float(damage[key].amount):
					damage[key] = {"target":e,"amount":amount,"owner":h.uid}
	if not heals.is_empty():
		for a in combat.heroes:
			if heals.has(a.uid):
				g._heal(a,float(heals[a.uid]))
	for hit in damage.values():
		g._damage(hit.target,float(hit.amount),"nun",int(hit.owner),"derived")

func death(g,e):
	var combat: CombatState = g.combat_state
	# A marked scheduled enemy pays once, even if another ally or the tower kills it.
	if not e.boss and not ActorFields.read_field(e,"generated",false) and ActorFields.read_field(e,"last_kind","")!="spectral" and marked(g,e):
		if bounty_cap(g)>0:
			g.bounty_earned = mini(bounty_cap(g),g.bounty_earned+1)
		if has(g,"hunter",16):
			for m in ActorFields.read_field(e,"bounty_marks",[]):
				if m.until>combat.elapsed:
					var h = g.early_upgrades.actor(g,int(m.owner))
					if not h.is_empty():
						g.early_upgrades.charge(g,h,0.2)
	if has(g,"mage",19) and not ActorFields.read_field(e,"no_burn_burst",false):
		for s in ActorFields.read_field(e,"statuses",[]):
			if s.kind=="burn" and s.hero=="mage" and s.left>0:
				var h = g.early_upgrades.actor(g,int(s.owner))
				if not h.is_empty():
					for a in g._nearby(e.p,1.4):
						g._damage(a,float(h.base.damage)*0.5,"mage",h.uid,"derived")
						if a.hp<=0:
							a.no_burn_burst = true
	if not ActorFields.read_field(e,"no_doom_proc",false):
		for mark in ActorFields.read_field(e,"doom_marks",[]):
			if mark.until<=combat.elapsed:
				continue
			var h = g.early_upgrades.actor(g,int(mark.owner))
			if h.is_empty():
				continue
			var radius = 1.25*(1.0+0.25*count(g,"warlock",[8,18]))
			var nearby = g._nearby(e.p,radius)
			for a in nearby.slice(0,4):
				g._damage(a,float(mark.damage),"warlock",h.uid,"derived")
				if a.hp<=0:
					a.no_doom_proc = true
			if has(g,"warlock",23) and not mark.get("transferred",false):
				var transferred = 0
				for a in nearby:
					if transferred>=2:
						break
					if a.hp>0 and not ActorFields.read_field(a,"doom_marks",[]).any(func(m): return m.owner==h.uid and m.until>combat.elapsed):
						var marks: Array = ActorFields.read_field(a,"doom_marks",[])
						marks.append(doom_mark(g,h,true))
						a.doom_marks = marks
						transferred += 1
			if h.summon=="" and has(g,"warlock",12):
				h.doom_stacks = mini(20,int(ActorFields.read_field(h,"doom_stacks",0))+1)
				h.doom_bonus = float(h.doom_stacks)*0.05
				if h.doom_stacks==20 and has(g,"warlock",24):
					h.demon = true
			if has(g,"warlock",20) and g.early_upgrades.cooldown(g,h,"last_doom_charge",1):
				g.early_upgrades.charge(g,h,0.05)
	if e.boss or ActorFields.read_field(e,"generated",false):
		return
	var h = g.early_upgrades.actor(g,int(ActorFields.read_field(e,"last_owner",-1)))
	if h.is_empty() or h.summon!="":
		return
	if h.base.id=="barbarian" and h.frenzy_until>combat.elapsed and has(g,"barbarian",12) and float(ActorFields.read_field(h,"frenzy_extra",0))<3:
		h.frenzy_until += 0.5
		h.frenzy_extra = float(ActorFields.read_field(h,"frenzy_extra",0))+0.5
	if h.base.id=="druid" and h.bear_until>combat.elapsed:
		h.bear_kills = int(ActorFields.read_field(h,"bear_kills",0))+1
		if has(g,"druid",23) and float(ActorFields.read_field(h,"bear_extra",0))<5:
			h.bear_until += 0.5
			h.bear_extra = float(ActorFields.read_field(h,"bear_extra",0))+0.5
	if h.blessing_until>combat.elapsed and has(g,"priest",20):
		h.blessed_kills = int(ActorFields.read_field(h,"blessed_kills",0))+1
		if h.blessed_kills%3==0:
			g.early_upgrades.charge(g,h,0.1)
