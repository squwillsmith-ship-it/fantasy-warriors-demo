extends RefCounted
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
	if not has(g,"dragonkin",24):
		return
	for h in g.heroes:
		if h.base.id=="dragonkin" and h.summon=="":
			var p = Vector2.from_angle(eggs.size()*1.7)*1.8
			eggs.append({"p":p,"owner":h.uid,"base":h.base.duplicate(true),"hatch":g.elapsed+30.0})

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
	var marks: Array = ActorFields.read_field(e,"bounty_marks",[])
	marks = marks.filter(func(m): return m.owner != h.uid and m.until > g.elapsed)
	marks.append({"owner":h.uid,"until":g.elapsed+float(spec.markDuration),"slow":float(spec.markSlow),"amp":float(spec.markAmplification)})
	e.bounty_marks = marks

func marked(g,e,uid: int = -1) -> bool:
	return ActorFields.read_field(e,"bounty_marks",[]).any(func(m): return m.until > g.elapsed and (uid < 0 or m.owner == uid))

func mark_value(g,e,field: String) -> float:
	var value = 0.0
	for m in ActorFields.read_field(e,"bounty_marks",[]):
		if m.until > g.elapsed:
			value = maxf(value,float(m[field]))
	return value

func bounty_cap(g) -> int:
	return 4 if has(g,"hunter",23) else (3 if has(g,"hunter",15) else (2 if has(g,"hunter",11) else 0))

func dogs(g,h) -> Array:
	return g.heroes.filter(func(a): return a.hp > 0 and a.summon == "hound" and ActorFields.read_field(a,"owner",-1) == h.uid)

func incoming(g,h,amount: float,source) -> float:
	var id = str(h.base.id)
	if h.summon!="":
		return amount
	if id == "knight" and has(g,id,4) and g.rng.randf() < 0.25+0.1*count(g,id,[8,15]):
		amount *= 0.35 if has(g,id,13) else 0.5
		if has(g,id,10) and not source.is_empty() and source.hp > 0 and source in g.enemies and g.early_upgrades.cooldown(g,h,"last_counter",1):
			g._damage(source,float(h.base.damage)*(0.75 if has(g,id,17) else 0.5),id,h.uid,"derived")
	if id == "barbarian" and h.frenzy_until > g.elapsed and has(g,id,16):
		amount *= 0.75
	if id == "druid" and h.bear_until > g.elapsed:
		amount *= 0.6 if has(g,id,19) else (0.8 if has(g,id,12) else 0.85)
	if id == "dragonkin":
		amount *= 0.8 if has(g,id,13) else (0.9 if has(g,id,9) else 1.0)
	if id == "beastmaster" and has(g,id,19):
		amount *= 1.0-minf(0.25,dogs(g,h).size()*0.05)
	if h.blessing_until > g.elapsed and has(g,"priest",16):
		amount *= 0.85
	return amount

func bash(g,h,spec: Dictionary):
	for e in g._nearby(h.p,float(spec.bashRadius)):
		e.stun = minf(0.5,float(spec.bashStunSeconds)) if e.boss else float(spec.bashStunSeconds)
		if has(g,"knight",21):
			e.bash_until = g.elapsed+float(e.stun)
		if has(g,"knight",3):
			g._damage(e,float(h.base.damage)*(0.75 if has(g,"knight",14) else 0.5),"knight",h.uid)
	if has(g,"knight",16):
		var amount = float(h.base.hp)*(0.25 if has(g,"knight",23) else 0.15)
		if h.shield_until<=g.elapsed or amount>=float(h.shield):
			g.early_upgrades.shield(g,h,amount,4)
			h.bash_shield = true

func shield_broken(g,h):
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
		h.aegis_guard_until = g.elapsed+3.0
	if has(g,"paladin",23):
		for e in g._nearby(h.p,1.25):
			g._damage(e,float(owner.base.damage)*0.5,"paladin",owner.uid,"derived")

func after_hit(g,h,before: float,source):
	var id = str(h.base.id)
	if id == "dragonkin" and h.summon=="" and h.hp < before:
		if has(g,id,10) and not source.is_empty() and source in g.enemies and source.hp > 0:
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
	elif h.summon=="" and id == "druid" and h.bear_until <= g.elapsed and has(g,id,24) and not ActorFields.read_field(h,"primal_instinct",false):
		h.primal_instinct = true
		h.hp = float(h.base.hp)*0.5
		h.charge = 0.0
		enter_bear(g,h,g.progression.special(g,id))
	elif h.summon == "undead" and not source.is_empty() and source in g.enemies:
		var owner = g.early_upgrades.actor(g,int(h.owner))
		if has(g,"necromancer",20) and not owner.is_empty():
			for e in g._nearby(h.p,1.25):
				g._damage(e,float(h.base.damage)*1.5,"necromancer",owner.uid,"derived")
		if has(g,"necromancer",19) and not ActorFields.read_field(h,"resurrected",false) and g.rng.randf() < 0.25:
			h.resurrected = true
			h.hp = float(h.base.hp)*0.5

func enter_bear(g,h,spec: Dictionary):
	h.bear_until = g.elapsed+float(spec.bearFormDurationSeconds)
	h.bear_active = true
	h.bear_kills = 0
	h.bear_extra = 0.0

func basic(g,h,target,damage: float):
	var id = str(h.base.id)
	match id:
		"knight":
			g._damage(target,damage,id,h.uid)
		"archer":
			var critical = crit(g)
			var amount = damage*(2.5 if has(g,id,22) else 2.0) if critical else damage
			g._damage(target,amount,id,h.uid)
			if critical and has(g,id,16):
				g.early_upgrades.charge(g,h,0.1)
			if has(g,id,20):
				var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
				var end = Vector2(h.p)+direction*float(h.base.range)
				var hits = g.enemies.filter(func(e): return e != target and e.hp > 0 and (Vector2(e.p)-Vector2(target.p)).dot(direction)>0 and Geometry2D.get_closest_point_to_segment(e.p,target.p,end).distance_to(e.p)<0.35)
				hits.sort_custom(func(a,b): return Vector2(target.p).distance_squared_to(a.p)<Vector2(target.p).distance_squared_to(b.p))
				if not hits.is_empty():
					g._damage(hits[0],amount*0.5,id,h.uid,"derived")
		"mage":
			var meteor = has(g,id,24) and h.basic_count%5 == 0
			var radius = 1.3*(1.0+0.25*count(g,id,[6,17]))*(2.0 if meteor else 1.0)
			var primary = damage*(1.25 if has(g,id,16) and g.early_upgrades.burning(target) else 1.0)*(2.0 if meteor else 1.0)
			var splash = float(h.base.damage)*(0.6+0.15*count(g,id,[7,21]))*(2.0 if meteor else 1.0)
			var nearby = g._nearby(target.p,radius).filter(func(e): return e != target)
			if has(g,id,8):
				g.early_upgrades.status(g,target,h,"burn",primary*(0.35 if has(g,id,9) else 0.25),3)
			g._damage(target,primary,id,h.uid)
			for e in nearby.slice(0,4):
				if has(g,id,8):
					g.early_upgrades.status(g,e,h,"burn",splash*(0.35 if has(g,id,9) else 0.25),3)
				g._damage(e,splash,id,h.uid,"derived")
		"hunter":
			if marked(g,target,h.uid):
				damage *= 1.0+(0.25 if has(g,id,12) else 0.0)+(0.5 if has(g,id,20) and target.hp < float(target.max_hp)*0.25 else 0.0)
			g._damage(target,damage,id,h.uid)
		"barbarian":
			var frenzy = h.frenzy_until > g.elapsed
			if has(g,id,20) and h.hp < float(h.base.hp)*0.25:
				damage *= 1.5
			if has(g,id,23) and h.basic_count%3 == 0:
				damage *= 2.0
			var radius = 1.3*(1.0+0.25*count(g,id,[6,14]))
			var full = frenzy and has(g,id,24)
			var cap = 12 if full else 4+count(g,id,[7,18])
			var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
			var actual = g._damage(target,damage,id,h.uid)
			var hit = 1
			for e in g._nearby(h.p,radius):
				if hit >= cap:
					break
				if e != target and (full or direction.dot((Vector2(e.p)-Vector2(h.p)).normalized()) >= cos(deg_to_rad(50))):
					actual += g._damage(e,damage*0.7,id,h.uid)
					hit += 1
			var life = 0.15 if has(g,id,22) else (0.1 if has(g,id,13) else (0.05 if has(g,id,8) else 0.0))
			g._heal(h,actual*life)
		"rogue":
			var stacks = g.early_upgrades.own(target,h,"poison")
			var cap = 6+2*count(g,id,[8,14,18])
			if has(g,id,16) and stacks.size() >= cap:
				var total = 0.0
				for s in stacks:
					total += float(s.dps)*float(s.left)
					target.statuses.erase(s)
				g._damage(target,total*(2.0 if has(g,id,21) else 1.5),id,h.uid,"derived")
			g._damage(target,damage,id,h.uid)
			for i in range(2 if has(g,id,20) and h.invisible_until > g.elapsed else 1):
				poison(g,h,target)
			h.combo = (int(h.combo)+1)%2
		"paladin":
			g._damage(target,damage,id,h.uid)
			g.hazards.append({"p":target.p,"left":2.0,"clock":0.0,"radius":1.1*(1.0+0.25*count(g,id,[7,22])),"dps":float(h.base.damage)*0.15*(1.0+0.25*count(g,id,[6,14]))*(2.0 if ActorFields.read_field(h,"next_patch",false) else 1.0),"hero":id,"owner":h.uid})
			h.next_patch = false
		"nun":
			h.combo = (int(h.combo)+1)%3
			g._damage(target,damage*(3.0 if has(g,id,19) else (2.0 if has(g,id,11) else 1.0)) if h.combo == 0 else damage,id,h.uid)
			if h.combo == 0:
				if not target.boss and int(ActorFields.read_field(target,"capturing",0)) == 0:
					var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE*0.8
					target.p = (Vector2(target.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*0.45).clamp(-half,half)
					g._enemy_moved(target)
				if has(g,id,12):
					g.early_upgrades.charge(g,h,0.15 if has(g,id,22) else 0.10)
				if has(g,id,16):
					var allies = g.heroes.filter(func(a): return a.hp > 0 and a.summon == "" and a.uid != h.uid and a.hp < a.base.hp)
					allies.sort_custom(func(a,b): return a.hp/a.base.hp < b.hp/b.base.hp)
					if not allies.is_empty():
						g._heal(allies[0],float(allies[0].base.hp)*0.05)
		"priest":
			if has(g,id,23):
				damage *= 1.0+minf(1.0,0.1*g.heroes.filter(func(a): return a.hp > 0 and a.summon == "" and a.uid != h.uid and a.blessing_until > g.elapsed).size())
			for k in range(1,4):
				g.pending_hits.append({"at":g.elapsed+k*0.3,"target":target,"damage":damage/3.0,"hero":id,"owner":h.uid})
		"shaman":
			var radius = 1.15*(1.0+0.25*count(g,id,[6,17]))
			var targets = [target]+g._nearby(target.p,radius).filter(func(e): return e != target).slice(0,4)
			for e in targets:
				e.weak_until = g.elapsed+3.0
				e.weak_amount = 0.15+0.05*count(g,id,[7,14])
				var amount = damage*(1.0 if e == target else 0.6)
				if has(g,id,12):
					g.early_upgrades.status(g,e,h,"corrosion",amount*0.3*(1.0+0.25*count(g,id,[13,21])),4)
				g._damage(e,amount,id,h.uid)
				if has(g,id,23) and h.basic_count%4 == 0:
					for i in range(2):
						g._damage(e,amount*0.5,id,h.uid,"derived")
			if has(g,id,16) and h.basic_count%4 == 0:
				for t in g.totems:
					if t.owner == h.uid and t.hp > 0:
						t.hp = minf(float(t.max_hp),float(t.hp)+float(t.max_hp)*0.2)
		"druid":
			if h.bear_until > g.elapsed:
				var actual = g._damage(target,damage*(1.0+g._sum("bearDamage",id)+(minf(1.0,int(ActorFields.read_field(h,"bear_kills",0))*0.1) if has(g,id,20) else 0.0)),id,h.uid)
				g._heal(h,actual*(0.25 if has(g,id,15) else (0.15 if has(g,id,11) else 0.0)))
			else:
				var end = Vector2(h.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*float(h.base.range)
				var width = 0.45*(1.0+0.25*count(g,id,[6,21]))
				var nearby = g.enemies.filter(func(e): return e != target and e.hp > 0 and Geometry2D.get_closest_point_to_segment(e.p,h.p,end).distance_to(e.p)<width)
				nearby.sort_custom(func(a,b): return Vector2(h.p).distance_squared_to(a.p)<Vector2(h.p).distance_squared_to(b.p))
				for e in [target]+nearby.slice(0,3+count(g,id,[5,14])):
					var amount = damage*(1.0 if e == target else 0.7)
					if has(g,id,10):
						g.early_upgrades.status(g,e,h,"thorns",amount*(0.5 if has(g,id,22) else 0.25),4)
					g._damage(e,amount,id,h.uid)
		"warlock":
			var marks: Array = ActorFields.read_field(target,"doom_marks",[]).filter(func(m): return m.owner != h.uid and float(m.until)>g.elapsed)
			marks.append(doom_mark(g,h,false))
			target.doom_marks = marks
			g._damage(target,damage*(1.0+float(ActorFields.read_field(h,"doom_bonus",0))),id,h.uid)
		"beastmaster":
			var actual = g._damage(target,damage*(1.5 if ActorFields.read_field(h,"werewolf",false) else 1.0),id,h.uid)
			target.beast_focus = g.elapsed+3.0
			if ActorFields.read_field(h,"werewolf",false):
				g._heal(h,actual*0.2)
			if has(g,id,11) and h.basic_count%3 == 0:
				for dog in dogs(g,h):
					dog.whip_boost = true
		"dragonkin":
			g._damage(target,damage,id,h.uid)
			var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
			var dest = Vector2(h.p)+direction*0.32
			if dest.length() > 1.2:
				h.p = dest
			if not target.boss and int(ActorFields.read_field(target,"capturing",0)) == 0:
				var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE*0.8
				target.p = (Vector2(target.p)+direction*0.6).clamp(-half,half)
				g._enemy_moved(target)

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
	return {"owner":h.uid,"until":g.elapsed+5.0*(1.0+0.25*count(g,"warlock",[6,15])),"damage":float(h.base.damage)*0.6*(1.0+0.25*count(g,"warlock",[7,13,22])),"transferred":transferred}

func special(g,h,target,spec: Dictionary) -> bool:
	var id = str(h.base.id)
	var third = (int(ActorFields.read_field(h,"casts",0))+1)%3 == 0
	match id:
		"knight":
			if h.p.distance_to(target.p) > 2.3:
				return false
			bash(g,h,spec)
		"archer":
			var number = int(spec.volleyArrowCount)*(2 if third and has(g,id,24) else 1)
			for e in g._nearby(target.p,float(spec.volleyRadius)).slice(0,number):
				var amount = float(spec.volleyDamage)*( (2.5 if has(g,id,22) else 2.0) if has(g,id,23) and crit(g) else 1.0)
				g._damage(e,amount,id,h.uid)
				if has(g,id,12):
					g.early_upgrades.status(g,e,h,"volley_bleed",amount*(0.5 if has(g,id,18) else 0.25),3)
		"mage":
			chain(g,h,target,spec,1)
			if third and has(g,id,23):
				var next = target if target.hp > 0 else g._nearest(target.p,g.enemies,float(spec.chainJumpRange))
				if not next.is_empty():
					chain(g,h,next,spec,0.5)
		"hunter":
			var current = g._hero_target(h)
			if current.is_empty():
				return false
			mark(g,h,current,spec)
		"barbarian":
			h.frenzy_until = g.elapsed+float(spec.frenzyDurationSeconds)
			h.frenzy_extra = 0.0
		"rogue":
			h.invisible_until = g.elapsed+float(spec.invisibilityDurationSeconds)
			if has(g,id,24):
				clouds.append({"p":h.p,"owner":h.uid,"expires":h.invisible_until,"next":g.elapsed+1.0})
		"paladin":
			var global_cast = third and has(g,id,24)
			var allies = g.heroes.filter(func(a): return a.hp>0 and a.summon=="" and (global_cast or (a.uid != h.uid and Vector2(a.p).distance_to(h.p)<=float(spec.shieldRadius))))
			if allies.is_empty():
				return false
			for a in allies:
				var amount = float(a.base.hp)*0.2*(1.0+0.25*count(g,id,[8,13,21]))
				if a.shield_until <= g.elapsed or amount >= float(a.shield):
					a.shield = amount
					a.shield_until = g.elapsed+float(spec.shieldDurationSeconds)
					a.aegis_owner = h.uid
					a.bash_shield = false
				if has(g,id,12):
					g._heal(a,float(a.base.hp)*0.075)
			if has(g,id,16):
				h.next_patch = true
		"nun":
			if ActorFields.read_field(h,"enlightened_until",0.0)>g.elapsed:
				return false
			if not g._allies_near(h.p,float(spec.sanctuaryRadius)).any(func(a): return a.hp<float(a.base.hp)-0.001):
				return false
			h.sanctuary_until = g.elapsed+float(spec.sanctuaryLifetimeSeconds)
			h.sanctuary_tick = 0.0
			h.sanctuary_active = true
			if third and has(g,id,24):
				h.enlightened_until = h.sanctuary_until
		"priest":
			var allies = g._allies_near(h.p,float(spec.blessingRadius)).filter(func(a): return a.uid != h.uid)
			if allies.is_empty():
				return false
			for a in allies:
				a.blessing_until = maxf(float(a.blessing_until),g.elapsed+float(spec.blessingDurationSeconds))
				if third and has(g,id,24):
					var base: Dictionary = a.base.duplicate(true)
					base.hp *= 0.15
					base.damage *= 0.5
					base.name = "Spectral "+str(base.name)
					var copy = g._new_actor(base,Vector2(a.p)+Vector2(0.35,0.2))
					copy.summon = "spectral"
					copy.owner = h.uid
					copy.owner_hero = ""
					copy.expires = g.elapsed+5.0
					g.heroes.append(copy)
		"shaman":
			g.totems = g.totems.filter(func(t): return t.owner != h.uid)
			var giant = third and has(g,id,24)
			var hp = float(spec.totemHealth)*(2.0 if giant else 1.0)
			g.totems.append({"p":Vector2(h.p)+Vector2(-0.3,0),"hp":hp,"max_hp":hp,"owner":h.uid,"expires":g.elapsed+float(spec.totemLifetimeSeconds),"radius":float(spec.totemAggroRadius)*(1.5 if giant else 1.0),"giant":giant,"pulse":g.elapsed+2.0})
		"druid":
			enter_bear(g,h,spec)
		"warlock":
			var own = ActorFields.read_field(target,"doom_marks",[]).any(func(m): return m.owner==h.uid and m.until>g.elapsed)
			var actual = g._damage(target,float(spec.siphonDamage)*(2.0 if own and has(g,id,16) else 1.0)*(1.5 if ActorFields.read_field(h,"demon",false) else 1.0),id,h.uid,"siphon")
			var healing = actual*0.5
			var healed = g._heal(h,healing)
			if has(g,id,11) and healing>healed:
				g.early_upgrades.shield(g,h,minf(float(h.base.hp)*(0.6 if has(g,id,17) else 0.3),float(h.shield)+healing-healed),5)
		"beastmaster":
			for i in range(2 if has(g,id,23) else 1):
				g._spawn_summon(h,"hound",Vector2(h.p)+Vector2(0.65,0.4+i*0.15),int(spec.maximumActiveHounds))
			if has(g,id,24) and int(ActorFields.read_field(h,"hounds_summoned",0))>=6:
				h.werewolf = true
				h.base.range = 1.3
		"dragonkin":
			var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
			var number = 0
			for e in g._nearby(h.p,float(spec.breathRange)):
				if number>=int(spec.breathTargets):
					break
				if direction.dot((Vector2(e.p)-Vector2(h.p)).normalized())>=cos(deg_to_rad(float(spec.breathConeDegrees)*0.5)):
					var amount = float(spec.breathDamage)*(2.0 if third and has(g,id,22) else 1.0)
					g._damage(e,amount,id,h.uid)
					if has(g,id,11):
						g.early_upgrades.status(g,e,h,"burn",amount*(0.5 if has(g,id,18) else 0.25),4)
					if has(g,id,23):
						g.hazards.append({"p":e.p,"left":5.0,"clock":0.0,"radius":0.8,"dps":float(spec.breathDamage)*0.1,"hero":id,"owner":h.uid})
					number += 1
			if number==0:
				return false
		_:
			return false
	return true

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
	for egg in eggs:
		if egg.hatch<=g.elapsed:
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
			young.next_breath = g.elapsed+10.0
			g.heroes.append(young)
	eggs = eggs.filter(func(e): return e.hatch>g.elapsed)
	for h in g.heroes:
		if h.hp>0 and h.summon=="young_dragon" and h.next_breath<=g.elapsed:
			var target = g._nearest(h.p,g.enemies,2.5)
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
				h.next_breath = g.elapsed+10.0
	for c in clouds:
		if c.expires>g.elapsed and c.next<=g.elapsed:
			c.next += 1.0
			var h = g.early_upgrades.actor(g,int(c.owner))
			if not h.is_empty():
				for e in g._nearby(c.p,1.5):
					poison(g,h,e)
	clouds = clouds.filter(func(c): return c.expires>g.elapsed)
	for t in g.totems:
		if t.hp>0 and t.expires>g.elapsed and t.get("giant",false) and t.pulse<=g.elapsed:
			t.pulse += 2.0
			var h = g.early_upgrades.actor(g,int(t.owner))
			if not h.is_empty():
				for e in g._nearby(t.p,1.15):
					e.weak_until = g.elapsed+3.0
					e.weak_amount = 0.15+0.05*count(g,"shaman",[7,14])
					g._damage(e,float(h.base.damage)*0.5,"shaman",h.uid,"derived")
	for h in g.heroes:
		if h.hp>0 and ActorFields.read_field(h,"bear_active",false) and h.bear_until<=g.elapsed:
			h.bear_active = false
			if has(g,"druid",16):
				g._heal(h,float(h.base.hp)*0.2)
	sanctuary(g,delta)

func sanctuary(g,delta: float):
	var spec: Dictionary = g.progression.special(g,"nun")
	var heals: Dictionary = {}
	var damage: Dictionary = {}
	for h in g.heroes:
		if h.hp<=0 or h.sanctuary_until<=g.elapsed-delta:
			continue
		var active = minf(delta,maxf(0.0,float(h.sanctuary_until)-(g.elapsed-delta)))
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
	for a in g.heroes:
		if heals.has(a.uid):
			g._heal(a,float(heals[a.uid]))
	for hit in damage.values():
		g._damage(hit.target,float(hit.amount),"nun",int(hit.owner),"derived")

func death(g,e):
	# A marked scheduled enemy pays once, even if another ally or the tower kills it.
	if not e.boss and not ActorFields.read_field(e,"generated",false) and ActorFields.read_field(e,"last_kind","")!="spectral" and marked(g,e):
		if bounty_cap(g)>0:
			g.bounty_earned = mini(bounty_cap(g),g.bounty_earned+1)
		if has(g,"hunter",16):
			for m in ActorFields.read_field(e,"bounty_marks",[]):
				if m.until>g.elapsed:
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
			if mark.until<=g.elapsed:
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
					if a.hp>0 and not ActorFields.read_field(a,"doom_marks",[]).any(func(m): return m.owner==h.uid and m.until>g.elapsed):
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
	if h.base.id=="barbarian" and h.frenzy_until>g.elapsed and has(g,"barbarian",12) and float(ActorFields.read_field(h,"frenzy_extra",0))<3:
		h.frenzy_until += 0.5
		h.frenzy_extra = float(ActorFields.read_field(h,"frenzy_extra",0))+0.5
	if h.base.id=="druid" and h.bear_until>g.elapsed:
		h.bear_kills = int(ActorFields.read_field(h,"bear_kills",0))+1
		if has(g,"druid",23) and float(ActorFields.read_field(h,"bear_extra",0))<5:
			h.bear_until += 0.5
			h.bear_extra = float(ActorFields.read_field(h,"bear_extra",0))+0.5
	if h.blessing_until>g.elapsed and has(g,"priest",20):
		h.blessed_kills = int(ActorFields.read_field(h,"blessed_kills",0))+1
		if h.blessed_kills%3==0:
			g.early_upgrades.charge(g,h,0.1)
