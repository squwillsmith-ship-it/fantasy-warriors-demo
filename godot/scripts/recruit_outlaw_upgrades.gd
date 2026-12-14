extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Recruit/Outlaw combat extensions. All counters belong to individual actors.
func charge(g,h,fraction: float):
	if h.hp > 0 and g.balance.abilities.has(h.base.id):
		var spec: Dictionary = g.balance.abilities[h.base.id]
		if spec.trigger == "autoCharge":
			var limit = float(spec.get("chargeSeconds",g.balance.combat.specialChargeSeconds))
			h.charge = minf(limit,float(h.charge)+limit*fraction)

func cooldown(g,h,key: String,seconds: float) -> bool:
	if g.elapsed-float(ActorFields.read_field(h,key,-INF)) < seconds:
		return false
	h[key] = g.elapsed
	return true

func crit(g) -> bool:
	var chance = 0.35 if g._owns("O-1-A-A4") else (0.20 if g._owns("O-1-A-A2") else 0.0)
	return chance > 0 and g.rng.randf() < chance

func own(e,h,kind: String) -> Array:
	return ActorFields.read_field(e,"statuses",[]).filter(func(s): return s.owner == h.uid and s.kind == kind and s.left > 0)

func status(g,e,h,kind: String,total: float,duration: float,cap: int = 1):
	if e.hp <= 0 or total <= 0:
		return
	duration *= 1.25 if g._owns("O-4-G2") else 1.0
	var list: Array = ActorFields.read_field(e,"statuses",[])
	var matches = own(e,h,kind)
	if matches.size() >= cap:
		matches.sort_custom(func(a,b): return a.left < b.left)
		list.erase(matches[0])
	list.append({"owner":h.uid,"hero":h.base.id,"kind":kind,"left":duration,"dps":total/duration})
	e.statuses = list

func burning(e) -> bool:
	return ActorFields.read_field(e,"statuses",[]).any(func(s): return s.kind == "burn" and s.left > 0)

func actor(g,uid: int):
	for h in g.heroes:
		if h.uid == uid and h.hp > 0:
			return h
	return {}

func shield(g,h,amount: float,duration: float):
	if h.hp > 0 and (float(h.shield_until) <= g.elapsed or amount >= float(h.shield)):
		h.shield = amount
		h.shield_until = g.elapsed+duration
		h.aegis_owner = -1
		h.bash_shield = false

func incoming(g,h,amount: float,source) -> float:
	if h.base.id == "knight":
		if g._owns("R-KNI-B"):
			h.incoming_count = int(ActorFields.read_field(h,"incoming_count",0))+1
			if h.incoming_count%5 == 0:
				amount *= 0.5
		if g._owns("O-1-K-A2") and g.rng.randf() < (0.4 if g._owns("O-1-K-A4") else 0.25):
			amount *= 0.5
			if g._owns("V2-KNI-01") and cooldown(g,h,"last_block_heal",2):
				g._heal(h,float(h.base.hp)*0.05)
			if g._owns("O-1-K-A3") and not source.is_empty() and source.hp > 0 and source in g.enemies and cooldown(g,h,"last_counter",1):
				g._damage(source,float(h.base.damage)*0.5,"knight",h.uid)
			if g._owns("O-1-K-A5") and cooldown(g,h,"last_block_charge",2):
				charge(g,h,0.10)
	if h.base.id == "barbarian" and h.frenzy_until > g.elapsed and g._owns("O-2-B-B4"):
		amount *= 0.75
	return amount

func archer(g,h,target,damage: float):
	if g._owns("R-ARC-B") and h.basic_count%4 == 0:
		damage *= 1.5
	var critical = crit(g)
	g._damage(target,damage*(2.0 if critical else 1.0),"archer",h.uid)
	if critical and g._owns("O-1-A-A5"):
		charge(g,h,0.1)
	if g._owns("R-ARC-D") and h.basic_count%5 == 0:
		status(g,target,h,"arrow_bleed",float(h.base.damage)*0.25,2)
	if g._owns("V2-ARC-02") and h.basic_count%5 == 0:
		g._damage(target,float(h.base.damage)*0.75,"archer",h.uid,"derived")

func mage(g,h,target,damage: float):
	var furnace = int(ActorFields.read_field(h,"furnace_shots",0)) > 0
	if furnace:
		h.furnace_shots -= 1
	var direct = damage*(1.5 if g._owns("O-1-MG-A4") and burning(target) else 1.0)*(1.5 if furnace else 1.0)
	var splash = float(h.base.damage)*0.6*(1.5 if furnace else 1.0)*(1.5 if g._owns("R-MAG-B") and h.basic_count == 1 else 1.0)
	var nearby = g._nearby(target.p,1.05*(1.4 if g._owns("O-1-MG-A3") else 1.0)).filter(func(e): return e != target)
	if g._owns("O-1-MG-A2"):
		status(g,target,h,"burn",direct*0.25,3)
	g._damage(target,direct,"mage",h.uid)
	if target.hp <= 0 and g._owns("R-MAG-D") and cooldown(g,h,"last_primary_charge",2):
		charge(g,h,0.1)
	if nearby.size() >= 2 and g._owns("V2-MAG-01") and cooldown(g,h,"last_crowd_charge",2):
		charge(g,h,0.1)
	for i in range(mini(4,nearby.size())):
		if g._owns("O-1-MG-A2"):
			status(g,nearby[i],h,"burn",splash*0.25,3)
		g._damage(nearby[i],splash,"mage",h.uid)

func barbarian(g,h,target,damage: float):
	var frenzy = h.frenzy_until > g.elapsed
	if frenzy:
		h.frenzy_attacks = int(ActorFields.read_field(h,"frenzy_attacks",0))+1
	var mult = 1.0+(float(ActorFields.read_field(h,"next_cleave",0)) if g._owns("V2-BAR-01") else 0.0)+(1.0 if g._owns("O-2-B-A4") and h.basic_count%3 == 0 else 0.0)+(2.0 if g._owns("V2-BAR-02") and frenzy and h.frenzy_attacks%5 == 0 else 0.0)
	var direction = (Vector2(target.p)-Vector2(h.p)).normalized()
	var actual = g._damage(target,damage*mult,"barbarian",h.uid)
	var killed = target.hp <= 0
	var count = 1
	for e in g._nearby(h.p,1.3):
		if count >= 4:
			break
		if e != target and direction.dot((Vector2(e.p)-Vector2(h.p)).normalized()) >= cos(deg_to_rad(50)):
			actual += g._damage(e,damage*0.7*mult,"barbarian",h.uid)
			killed = killed or e.hp <= 0
			count += 1
	h.next_cleave = minf(0.5,(count-1)*0.1)
	if g._owns("O-2-B-A3"):
		g._heal(h,actual*0.1*(2.0 if frenzy and g._owns("O-2-B-B5") else 1.0))
	if killed and g._owns("R-BAR-B"):
		g._heal(h,float(h.base.hp)*0.05)

func rogue(g,h,target,damage: float):
	h.combo = (int(h.combo)+1)%2
	if g._owns("R-ROG-B") and h.basic_count%5 == 0:
		damage *= 1.5
	var old = own(target,h,"poison")
	if g._owns("O-2-R-A5") and old.size() == 6:
		var total = 0.0
		for s in old:
			total += float(s.dps)*float(s.left)
			target.statuses.erase(s)
		g._damage(target,total*1.5,"rogue",h.uid,"derived")
	g._damage(target,damage,"rogue",h.uid)
	if g._owns("O-2-R-A2"):
		for i in range(2 if g._owns("O-2-R-B5") and h.invisible_until > g.elapsed else 1):
			status(g,target,h,"poison",float(h.base.damage)*0.35,4,6 if g._owns("O-2-R-A4") else 3)
	if g._owns("R-ROG-D") and h.invisible_until > g.elapsed and int(ActorFields.read_field(h,"smoke_heals",0)) < 2:
		var targets: Array = ActorFields.read_field(h,"smoke_targets",[])
		var key = ActorFields.read_field(target,"uid",ActorFields.read_field(target,"p"))
		if not key in targets:
			targets.append(key)
			h.smoke_targets = targets
			h.smoke_heals = int(ActorFields.read_field(h,"smoke_heals",0))+1
			g._heal(h,float(h.base.hp)*0.05)

func tick(g,delta: float):
	for e in g.enemies:
		for s in ActorFields.read_field(e,"statuses",[]):
			if e.hp <= 0:
				break
			var active = minf(delta,float(s.left))
			s.left -= active
			var actual = g._damage(e,float(s.dps)*active,s.hero,int(s.owner),s.kind)
			if actual > 0 and s.kind == "burn" and s.hero == "dragonkin" and g._owns("V2-DRA-01"):
				var dragon = actor(g,s.owner)
				if not dragon.is_empty():
					if g.elapsed-float(ActorFields.read_field(dragon,"burn_window",-INF)) >= 2.0:
						dragon.burn_window = g.elapsed
						dragon.burn_charge = 0.0
					if float(ActorFields.read_field(dragon,"burn_charge",0)) < 0.1:
						charge(g,dragon,0.05)
						dragon.burn_charge = float(ActorFields.read_field(dragon,"burn_charge",0))+0.05
			if s.kind == "burn" and s.hero == "dragonkin" and g.design_rules.has(g,"dragonkin",20):
				var dragon = actor(g,s.owner)
				if not dragon.is_empty():
					g._heal(dragon,actual*0.1)
			if s.kind == "poison" and g.design_rules.has(g,"rogue",23):
				var owner = actor(g,s.owner)
				if not owner.is_empty():
					g._heal(owner,actual*0.1)
		e.statuses = ActorFields.read_field(e,"statuses",[]).filter(func(s): return s.left > 0.000001)
	for h in g.heroes:
		if h.hp <= 0:
			continue
		if ActorFields.read_field(h,"frenzy_active",false) and h.frenzy_until <= g.elapsed:
			h.frenzy_active = false
			if g._owns("R-BAR-D") and int(ActorFields.read_field(h,"frenzy_kills",0)) >= 3:
				shield(g,h,float(h.base.hp)*0.2,4)
		if ActorFields.read_field(h,"smoke_active",false) and h.invisible_until <= g.elapsed:
			h.smoke_active = false
			if g._owns("V2-ROG-02"):
				for e in g.enemies:
					var total = 0.0
					for s in own(e,h,"poison"):
						total += float(s.dps)*float(s.left)
					g._damage(e,total*0.25,"rogue",h.uid,"derived")

func death(g,e):
	if g._owns("O-1-MG-A5") and not ActorFields.read_field(e,"no_burn_burst",false):
		for s in ActorFields.read_field(e,"statuses",[]):
			if s.kind == "burn" and s.hero == "mage" and s.left > 0:
				var h = actor(g,s.owner)
				if not h.is_empty():
					for other in g._nearby(e.p,1.4):
						g._damage(other,float(h.base.damage)*0.5,"mage",h.uid,"derived")
						if other.hp <= 0:
							other.no_burn_burst = true
	for h in g.heroes:
		if h.hp <= 0 or h.base.id != "hunter":
			continue
		var stacks = ActorFields.read_field(e,"bleeds",[]).filter(func(b): return b.owner == h.uid and b.left > 0)
		if stacks.size() >= 3 and g._owns("V2-HUN-02") and not ActorFields.read_field(e,"no_bleed_burst",false):
			var total = 0.0
			for b in stacks:
				total += float(b.damage)*float(b.left)/0.5
			for other in g._nearby(e.p,1.25):
				g._damage(other,total,"hunter",h.uid,"derived")
				if other.hp <= 0:
					other.no_bleed_burst = true
		if not stacks.is_empty() and g._owns("R-HUN-D") and g.traps.any(func(t): return t.get("owner",-1) == h.uid and Vector2(t.p).distance_to(e.p) <= t.radius) and cooldown(g,h,"last_trap_kill",2):
			charge(g,h,0.15)
	if e.boss or ActorFields.read_field(e,"generated",false):
		return
	var killer = actor(g,int(ActorFields.read_field(e,"last_owner",-1)))
	if killer.is_empty():
		return
	if killer.base.id == "hunter" and ActorFields.read_field(e,"last_kind","") == "hunterBleed" and g._owns("O-2-H-A5"):
		g._heal(killer,float(killer.base.hp)*0.05)
	if killer.base.id == "barbarian" and killer.frenzy_until > g.elapsed:
		killer.frenzy_kills = int(ActorFields.read_field(killer,"frenzy_kills",0))+1
		if g._owns("O-2-B-B3") and float(ActorFields.read_field(killer,"frenzy_extra",0)) < 3:
			killer.frenzy_extra = float(ActorFields.read_field(killer,"frenzy_extra",0))+0.5
			killer.frenzy_until += 0.5
