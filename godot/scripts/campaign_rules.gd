extends RefCounted
const ActorFields = preload("res://core/entities/actor_state.gd")
# Audit campaign progression and Endless normalization; skins are rarity-first.
const COEFFICIENTS = [0.8,1.0,0.55,1.0,1.15,1.15,0.75,0.95,1.1,1.25]
const VARIANTS = [
	{"key":"default","rarity":0,"multiplier":1.0,"color":""},
	{"key":"azure","rarity":0,"multiplier":1.0,"color":"#508cbf"},
	{"key":"ember","rarity":0,"multiplier":1.0,"color":"#b76549"},
	{"key":"epic","rarity":1,"multiplier":1.5,"color":"#9464c6"},
	{"key":"legendary","rarity":2,"multiplier":2.0,"color":"#d4aa55"}
]
func wave(w: int) -> Dictionary:
	var family = 1+(w-1)%10
	return {"family":family,"boss":1+(int(w/5)-1)%10 if w%5 == 0 else 0,"slots":mini(120,int(round(80.0/COEFFICIENTS[family-1]))+2*(w-1)),"hp":1.0+0.04*(w-1),"damage":1.0+0.025*(w-1),"speed":minf(1.35,1.0+0.005*(w-1))}

func invasion(stage: int,p: int,protected: bool,w: int = 0) -> bool:
	if protected or p < 5:
		return false
	if w > 0:
		if w%5 != 0:
			return false
		var j = int(w/5)
		return j%2 == 0 or p >= 6+int(floor(((j-1)%10)/2.0))
	return stage%2 == 0 or p >= 6+int(floor(stage/2.0))

func normal_stats(g,family: int,elite: bool) -> Dictionary:
	var profile: Dictionary = g.balance.stages[family-1]
	var original: Dictionary = profile.basic
	var b = original.duplicate(true)
	b.hp = 33.0*COEFFICIENTS[family-1]
	b.damage = 10.5*clampf(float(original.damage)/10.5,0.65,1.15)
	if not elite:
		return b
	var e = profile.elite.duplicate(true)
	e.hp = float(b.hp)*float(e.hp)/float(original.hp)
	e.damage = float(b.damage)*float(e.damage)/float(original.damage)
	return e

func boss_stats(g,family: int,phase: int = 1) -> Dictionary:
	var b: Dictionary = g.balance.stages[family-1].boss
	var s: Dictionary = b.phases[phase-1].duplicate(true) if family == 10 else b.duplicate(true)
	var raw_damage = float(b.phases[0].damage) if family == 10 else float(b.damage)
	var base = 14.0*clampf(raw_damage/16.0,0.75,1.4)
	s.hp = 700.0
	if family == 1:
		s.hp = 2.0*(700.0-4.0*33.0*0.8)
	elif family == 10:
		var total = 0.0
		for p in b.phases:
			total += float(p.hp)
		s.hp = 700.0*float(b.phases[phase-1].hp)/total
	s.damage = base*(float(b.phases[phase-1].damage)/raw_damage if family == 10 else 1.0)
	return s

func legion(g,family: int,index: int) -> Dictionary:
	var refs = [30,34,45,53,61,77,85,101,110,127]
	var b: Dictionary = g.balance.stages[family-1].boss
	var d = float(b.phases[0].damage) if family == 10 else float(b.damage)
	var reference = float(refs[family-1])
	if g._endless_active():
		reference = 84.0
		d = float(boss_stats(g,family).damage)
	return {"hp":round(reference*[1.0,0.8,1.2][index]),"damage":d*[0.8,0.65,1.0][index],"speed":[0.65,0.8,0.55][index],"attackPeriod":[1.6,1.5,1.9][index],"firstDelay":0.0}

func faction_step(g,e) -> bool:
	var index = int(e.faction_index)
	if index == 2 and float(ActorFields.read_field(e,"slam_at",0)) > 0:
		if g.elapsed >= float(e.slam_at):
			for h in g._allies_near(e.p,1.5):
				g._hit_hero(h,float(e.damage)*1.25,false,e)
			e.slam_at = 0.0
			e.next_ability = g.elapsed+10.0
		return true
	if g.elapsed < float(e.next_ability):
		return false
	match index:
		0: e.first_shield = true
		1:
			var living = g.heroes.filter(func(h): return h.hp > 0 and h.summon == "")
			if not living.is_empty():
				var h = living[g.rng.randi_range(0,living.size()-1)]
				for a in g._allies_near(h.p,1.2):
					if a != h:
						g._hit_hero(a,float(e.damage)*0.5,false,e)
		2:
			e.slam_at = g.elapsed+1.0
			return true
	e.next_ability = g.elapsed+10.0
	return false

func skin_pool(g,only_owned: bool,hero_id: String = "") -> Array:
	var pool: Array = []
	for id in g.heroes_by_id:
		if hero_id != "" and hero_id != id:
			continue
		if hero_id == "" and not id in g.discovered_heroes:
			continue
		for variant in VARIANTS:
			var s = variant.duplicate(true)
			s.id = id+":"+str(s.key)
			if only_owned and s.key != "default" and not s.id in g.owned_skins:
				continue
			if not only_owned and s.key == "default":
				continue
			pool.append(s)
	return pool

func pick_skin(g,pool: Array,weights: Array) -> Dictionary:
	var groups = [[],[],[]]
	for s in pool:
		groups[s.rarity].append(s)
	var total = 0
	for i in range(3):
		if not groups[i].is_empty():
			total += int(weights[i])
	if total == 0:
		return {}
	var roll = g.rng.randf()*total
	for i in range(3):
		if groups[i].is_empty():
			continue
		roll -= weights[i]
		if roll <= 0:
			return groups[i][g.rng.randi_range(0,groups[i].size()-1)]
	return pool.back()

func box(g,royal: bool = false) -> Dictionary:
	var pool = skin_pool(g,false)
	var missing = pool.filter(func(s): return not s.id in g.owned_skins)
	if g.prestige < 3 or missing.is_empty() or g.shards < 1.0:
		return {}
	var skin = pick_skin(g,missing if g.skin_streak >= 3 else pool,[60,30,10])
	var duplicate = skin.id in g.owned_skins
	g.shards = round((g.shards-1.0+(0.05 if duplicate else 0.0))*100.0)/100.0
	if duplicate:
		g.skin_streak = mini(3,g.skin_streak+1)
	else:
		g.owned_skins.append(skin.id)
		g.skin_streak = 0
	return {"skin":skin,"duplicate":duplicate}

func deploy_skin(g,base: Dictionary) -> Dictionary:
	var out = base.duplicate(true)
	var skin = pick_skin(g,skin_pool(g,true,base.id),[75,20,5])
	if not skin.is_empty():
		out.hp *= float(skin.multiplier)
		out.damage *= float(skin.multiplier)
		if skin.color != "":
			out.color = skin.color
		out.skin = skin.id
		out.skin_multiplier = skin.multiplier
	return out
