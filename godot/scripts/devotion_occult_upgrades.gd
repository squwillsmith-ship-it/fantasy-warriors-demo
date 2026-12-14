extends RefCounted
# Devotion / Occult actor-local effects. Uses the shared damage and status service.
func aegis(g,h: Dictionary,spec: Dictionary,allies: Array):
	h.aegis_cast = int(h.get("aegis_cast",0))+1
	h.aegis_refund = 0.0
	for a in allies:
		var amount = float(a.base.hp)*0.20*(1.0+(0.35 if g._owns("O-3-P-B2") else 0.0)+(0.25 if g._owns("R-PAL-B") and a.hp < float(a.base.hp)*0.5 else 0.0))
		if float(a.shield_until) <= g.elapsed or amount >= float(a.shield):
			a.shield = amount
			a.shield_until = g.elapsed+float(spec.shieldDurationSeconds)
			a.aegis_owner = h.uid
			a.aegis_cast = h.aegis_cast
		if g._owns("O-3-P-B3"):
			g._heal(a,float(a.base.hp)*0.075)
	if g._owns("O-3-P-A5"):
		h.next_patch = true

func shield_broken(g,h: Dictionary):
	var owner = g.early_upgrades.actor(g,int(h.get("aegis_owner",-1)))
	h.aegis_owner = -1
	if owner.is_empty():
		return
	if g._owns("O-3-P-B5"):
		h.aegis_guard_until = g.elapsed+3.0
	if g._owns("R-PAL-D") and owner.get("aegis_cast",-1) == h.get("aegis_cast",-2) and float(owner.get("aegis_refund",0)) < 0.2:
		owner.aegis_refund = float(owner.get("aegis_refund",0))+0.1
		g.early_upgrades.charge(g,owner,0.1)
	if g._owns("V2-PAL-02"):
		owner.broken_shields = int(owner.get("broken_shields",0))+1
		if owner.broken_shields%5 == 0 and g.early_upgrades.cooldown(g,owner,"last_break_charge",2):
			g.early_upgrades.charge(g,owner,0.25)

func hammer(g,h: Dictionary,target: Dictionary,damage: float):
	g._damage(target,damage*(1.5 if h.get("next_hammer",false) else 1.0),"paladin",h.uid)
	h.next_hammer = false
	g.hazards.append({"p":target.p,"left":4.0 if g._owns("V2-PAL-01") and h.basic_count%3 == 0 else 2.0,"clock":0.0,"radius":1.1,"dps":float(h.base.damage)*0.15*(1.5 if g._owns("O-3-P-A2") else 1.0)*(2.0 if h.get("next_patch",false) else 1.0),"hero":"paladin","owner":h.uid})
	h.next_patch = false

func combo(g,h: Dictionary,target: Dictionary,damage: float):
	h.combo = (int(h.combo)+1)%3
	g._damage(target,damage*float(h.get("combo_boost",1))*(2.0 if h.combo == 0 and g._owns("O-3-N-A3") else 1.0),"nun",h.uid)
	if h.combo != 0:
		return
	if not target.boss and int(target.get("capturing",0)) == 0:
		var half = g.FIELD.size/g.SCALE/2.0-Vector2.ONE*0.8
		target.p = (Vector2(target.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*0.45).clamp(-half,half)
	if g._owns("O-3-N-A4"):
		g.early_upgrades.charge(g,h,0.1)
	if g._owns("O-3-N-A5"):
		g._heal(h,float(h.base.hp)*0.05)
	if g._owns("R-NUN-D"):
		g._heal(h,float(h.base.hp)*0.05)
	h.combo_boost = 1.0+(0.25 if g._owns("O-3-N-A5") else 0.0)+(1.0 if h.get("sanctuary_combo",false) else 0.0)
	h.sanctuary_combo = false

func sanctuary_tick(g,delta: float):
	var spec: Dictionary = g.progression.special(g,"nun")
	var heals: Dictionary = {}
	var tick = float(spec.sanctuaryTickIntervalSeconds)
	for h in g.heroes:
		if h.hp <= 0 or float(h.sanctuary_until) <= g.elapsed-delta:
			continue
		h.sanctuary_tick += minf(delta,maxf(0.0,float(h.sanctuary_until)-(g.elapsed-delta)))
		var ticks = int(floor((float(h.sanctuary_tick)+0.000001)/tick))
		if ticks <= 0:
			continue
		h.sanctuary_tick -= ticks*tick
		for a in g._allies_near(h.p,float(spec.sanctuaryRadius)):
			if a == h and not bool(spec.sanctuarySelfHealingAllowed):
				continue
			var amount = float(spec.sanctuaryHealPerSecond)*tick*ticks*(2.0 if g._owns("O-3-N-B5") and a.hp < float(a.base.hp)*0.25 else 1.0)
			if not heals.has(a.uid) or amount > float(heals[a.uid].amount):
				heals[a.uid] = {"amount":amount,"owner":h}
	for a in g.heroes:
		if not heals.has(a.uid):
			continue
		var record: Dictionary = heals[a.uid]
		var h: Dictionary = record.owner
		var actual = g._heal(a,float(record.amount))
		if g._owns("O-3-N-B4") and float(record.amount) > actual:
			var amount = minf(float(a.base.hp)*0.2,float(a.shield)+float(record.amount)-actual)
			g.early_upgrades.shield(g,a,amount,4)
		if actual <= 0:
			continue
		var healed: Array = h.get("sanctuary_healed",[])
		if not a.uid in healed:
			healed.append(a.uid)
		h.sanctuary_healed = healed
		if g._owns("R-NUN-B") and a.uid != h.uid:
			var budget = maxf(0.0,float(h.base.hp)*0.1-float(h.get("sanctuary_self_heal",0)))
			h.sanctuary_self_heal = float(h.get("sanctuary_self_heal",0))+g._heal(h,minf(budget,actual*0.2))
		if g._owns("V2-NUN-01"):
			h.sanctuary_total = float(h.get("sanctuary_total",0))+actual
			if h.sanctuary_total >= 20:
				h.sanctuary_combo = true
				h.sanctuary_total = fmod(float(h.sanctuary_total),20.0)
	for h in g.heroes:
		if h.get("sanctuary_active",false) and (h.hp <= 0 or h.sanctuary_until <= g.elapsed):
			h.sanctuary_active = false
			if h.hp > 0 and g._owns("V2-NUN-02"):
				for a in g.heroes:
					if a.hp > 0 and a.uid in h.get("sanctuary_healed",[]):
						g.early_upgrades.shield(g,a,float(a.base.hp)*0.15,4)

func vial(g,h: Dictionary,target: Dictionary,damage: float):
	var owned_totems = g.totems.filter(func(t): return t.owner == h.uid and t.hp > 0)
	damage *= 1.0+float(h.get("corrosion_bonus",0))+(2.0 if h.get("totem_vengeance",false) else 0.0)+(0.25 if g._owns("O-4-S-B4") and not owned_totems.is_empty() else 0.0)
	if g._owns("R-SHA-B") and h.basic_count%3 == 0:
		damage *= 1.5
	h.corrosion_bonus = 0.0
	h.totem_vengeance = false
	var nearby = g._nearby(target.p,1.15).filter(func(e): return e != target)
	var targets = [target]+nearby.slice(0,4)
	for e in targets:
		e.weak_until = g.elapsed+3.0
		var amount = damage*(1.0 if e == target else 0.6)
		if g._owns("O-4-S-A2"):
			g.early_upgrades.status(g,e,h,"corrosion",amount*0.3,4)
		g._damage(e,amount,"shaman",h.uid)
		if g._owns("O-4-S-A3") and h.basic_count%4 == 0:
			g._damage(e,amount*0.5,"shaman",h.uid,"derived")
	if g._owns("V2-SHA-01") and h.basic_count%4 == 0:
		for t in owned_totems:
			t.hp = minf(float(t.max_hp),float(t.hp)+float(t.max_hp)*0.2)

func hit_totem(g,t: Dictionary,amount: float):
	if t.hp <= 0 or amount <= 0:
		return
	t.hp -= amount
	var h = g.early_upgrades.actor(g,int(t.owner))
	t.hit_count = int(t.get("hit_count",0))+1
	if not h.is_empty() and g._owns("O-4-S-B3") and t.hit_count%5 == 0:
		g.early_upgrades.charge(g,h,0.1)
	if t.hp <= 0:
		if not h.is_empty() and g._owns("V2-SHA-02"):
			h.totem_vengeance = true
		if g._owns("O-4-S-B5") and not t.get("reformed",false) and t.expires > g.elapsed:
			t.reformed = true
			t.hp = float(t.max_hp)*0.3

func tick(g):
	for t in g.totems:
		if t.hp > 0 and t.expires <= g.elapsed and g._owns("R-SHA-D"):
			var owner = g.early_upgrades.actor(g,int(t.owner))
			if not owner.is_empty():
				g._heal(owner,float(owner.base.hp)*0.1)
	for h in g.heroes:
		if h.hp > 0 and h.get("bear_active",false) and h.bear_until <= g.elapsed:
			h.bear_active = false
			if g._owns("R-DRU-D"):
				g._heal(h,float(h.base.hp)*0.1)

func vine(g,h: Dictionary,target: Dictionary,damage: float,derived: bool = false):
	var end = Vector2(h.p)+(Vector2(target.p)-Vector2(h.p)).normalized()*float(h.base.range)
	var nearby = g.enemies.filter(func(e): return e != target and e.hp > 0 and Geometry2D.get_closest_point_to_segment(e.p,h.p,end).distance_to(e.p) < 0.45)
	nearby.sort_custom(func(a,b): return Vector2(h.p).distance_squared_to(a.p) < Vector2(h.p).distance_squared_to(b.p))
	for e in [target]+nearby.slice(0,3):
		var amount = damage*(1.0 if e == target else 0.7)
		if g._owns("O-4-D-A2"):
			g.early_upgrades.status(g,e,h,"thorns",amount*0.25,4)
		g._damage(e,amount,"druid",h.uid,"derived" if derived else "direct")

func druid(g,h: Dictionary,target: Dictionary,damage: float):
	if h.bear_until > g.elapsed:
		var actual = g._damage(target,damage*(1.0+g._sum("bearDamage","druid")),"druid",h.uid)
		h.claws = int(h.get("claws",0))+1
		if g._owns("O-4-D-B4"):
			g._heal(h,actual*0.25)
		if g._owns("O-4-D-B5") and h.claws%3 == 0:
			vine(g,h,target,damage,true)
	else:
		h.vines = int(h.get("vines",0))+1
		vine(g,h,target,damage)
		if g._owns("O-4-D-A3") and h.vines%3 == 0:
			g._heal(h,float(h.base.hp)*0.05)
		if g._owns("O-4-D-A4") and h.vines%4 == 0:
			vine(g,h,target,damage*0.5,true)

func warlock(g,h: Dictionary,target: Dictionary,damage: float):
	var marks: Array = target.get("doom_marks",[])
	marks = marks.filter(func(m): return m.owner != h.uid and float(m.until) > g.elapsed)
	marks.append({"owner":h.uid,"until":g.elapsed+5.0*(1.5 if g._owns("O-4-W-A2") else 1.0),"damage":float(h.base.damage)*0.6*(1.5 if g._owns("O-4-W-A3") else 1.0)})
	target.doom_marks = marks
	g._damage(target,damage*(1.0+float(h.get("doom_bonus",0))+float(h.get("siphon_bonus",0))),"warlock",h.uid)

func siphon(g,h: Dictionary,target: Dictionary,spec: Dictionary):
	var marked = target.get("doom_marks",[]).any(func(m): return m.owner == h.uid and m.until > g.elapsed)
	var actual = g._damage(target,g._timed_damage(h,float(spec.siphonDamage))*(1.5 if g._owns("O-4-W-B2") else 1.0),"warlock",h.uid,"siphon")
	var healing = actual*0.5*(1.25 if marked and g._owns("R-WAR-B") else 1.0)
	var healed = g._heal(h,healing)
	if g._owns("O-4-W-B4") and healing > healed:
		g.early_upgrades.shield(g,h,minf(float(h.base.hp)*0.3,float(h.shield)+healing-healed),5)
	if g._owns("O-4-W-B5"):
		h.siphon_bonus = minf(0.5,float(h.get("siphon_bonus",0))+0.1)

func death(g,e: Dictionary):
	if not e.get("no_doom_proc",false):
		for mark in e.get("doom_marks",[]):
			if float(mark.until) <= g.elapsed:
				continue
			var h = g.early_upgrades.actor(g,int(mark.owner))
			if h.is_empty():
				continue
			var damage = float(mark.damage)*(3.0 if g._owns("V2-WAR-02") and e.get("last_kind","") == "siphon" and e.get("last_owner",-1) == h.uid else 1.0)
			var nearby = g._nearby(e.p,1.25)
			for other in nearby.slice(0,4):
				g._damage(other,damage,"warlock",h.uid,"derived")
				if other.hp <= 0:
					other.no_doom_proc = true
			if g._owns("O-4-W-A5"):
				g.hazards.append({"p":e.p,"left":3.0,"clock":0.0,"radius":1.25,"dps":damage*0.5/3.0,"hero":"warlock","owner":h.uid,"no_doom":true})
			if g._owns("O-4-W-A4"):
				h.doom_bonus = minf(1.0,float(h.get("doom_bonus",0))+0.05)
			if g._owns("V2-WAR-01") and g.early_upgrades.cooldown(g,h,"last_doom_charge",1):
				g.early_upgrades.charge(g,h,0.05)
			if g._owns("R-WAR-D") and h.hp < float(h.base.hp)*0.5 and g.early_upgrades.cooldown(g,h,"last_doom_heal",1):
				g._heal(h,float(h.base.hp)*0.03)
	if e.boss or e.get("generated",false):
		return
	var owner = int(e.get("last_owner",-1))
	for h in g.heroes:
		if h.hp <= 0 or h.summon != "":
			continue
		if h.base.id == "priest" and h.uid != owner and e.get("last_hero","") != "" and g._owns("R-PRI-B") and g.early_upgrades.cooldown(g,h,"last_ally_kill",2):
			g.early_upgrades.charge(g,h,0.03)
		if h.base.id == "shaman" and g._owns("O-4-S-A5") and not g.early_upgrades.own(e,h,"corrosion").is_empty():
			h.corrosion_bonus = minf(1.0,float(h.get("corrosion_bonus",0))+0.25)
		if h.uid != owner:
			continue
		if h.base.id == "priest" and g._owns("O-3-PR-A5"):
			g.early_upgrades.charge(g,h,0.15)
		if h.base.id == "druid" and h.bear_until <= g.elapsed and g._owns("O-4-D-A5"):
			g.early_upgrades.charge(g,h,0.1)
		if h.blessing_until > g.elapsed:
			h.blessed_kills = int(h.get("blessed_kills",0))+1
			if g._owns("O-3-PR-B5") and h.blessed_kills%3 == 0:
				g.early_upgrades.charge(g,h,0.1)
			if g._owns("V2-PRI-01") and h.blessed_kills%5 == 0:
				g._heal(h,float(h.base.hp)*0.05)
