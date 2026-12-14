extends RefCounted
# Structural progression and verified effect registry from audit-v1.20.2.
const KINDS = ["flatSpecial","summonRate","fieldMedic","designHook","slots","coins","chargeStart","rate","walk","firstBlood","discount","hp","startShield","chargeRate","damage","extraUP","summonAll","fullCharge","towerHP","towerDamage","towerRate","towerFlat","pierce","splash","twin","overload","merchant","special","summonHP","summonDamage","lowEnemy","smokeDamage","eliteBoss","bearDamage","rampRate","rampBonus","frenzyBonus","spell"]
const COMBAT = ["O-3-G2","O-5-G2","O-5-G4","O-1-K-B3","O-1-K-B5","O-1-MG-A3","O-2-H-A2","O-3-P-B2","O-3-P-B3","O-4-S-A4","O-4-D-B5","O-4-W-B2","O-5-BM-B5","O-5-NE-B5","O-5-DR-A4","O-1-K-A1","O-1-K-A2","O-1-K-A3","O-1-K-A4","O-1-K-A5","O-1-K-B1","O-1-K-B2","O-1-K-B4","O-1-A-A1","O-1-A-A2","O-1-A-A3","O-1-A-A4","O-1-A-A5","O-1-A-B1","O-1-A-B2","O-1-A-B3","O-1-A-B4","O-1-A-B5","O-1-MG-A1","O-1-MG-A2","O-1-MG-A4","O-1-MG-A5","O-1-MG-B1","O-1-MG-B2","O-1-MG-B3","O-1-MG-B4","O-1-MG-B5","O-2-H-A1","O-2-H-A3","O-2-H-A4","O-2-H-A5","O-2-H-B1","O-2-H-B2","O-2-H-B3","O-2-H-B4","O-2-H-B5","O-2-B-A1","O-2-B-A2","O-2-B-A3","O-2-B-A4","O-2-B-A5","O-2-B-B1","O-2-B-B2","O-2-B-B3","O-2-B-B4","O-2-B-B5","O-2-R-A1","O-2-R-A2","O-2-R-A3","O-2-R-A4","O-2-R-A5","O-2-R-B1","O-2-R-B2","O-2-R-B3","O-2-R-B4","O-2-R-B5","V2-KNI-01","V2-KNI-02","V2-ARC-01","V2-ARC-02","V2-MAG-01","V2-MAG-02","V2-HUN-01","V2-HUN-02","V2-BAR-01","V2-BAR-02","V2-ROG-01","V2-ROG-02","R-KNI-A","R-KNI-B","R-KNI-C","R-KNI-D","R-KNI-E","R-ARC-A","R-ARC-B","R-ARC-C","R-ARC-D","R-ARC-E","R-MAG-A","R-MAG-B","R-MAG-C","R-MAG-D","R-MAG-E","R-HUN-A","R-HUN-B","R-HUN-C","R-HUN-D","R-HUN-E","R-BAR-A","R-BAR-B","R-BAR-C","R-BAR-D","R-BAR-E","R-ROG-A","R-ROG-B","R-ROG-C","R-ROG-D","R-ROG-E","O-3-P-A1","O-3-P-A2","O-3-P-A3","O-3-P-A4","O-3-P-A5","O-3-P-B1","O-3-P-B4","O-3-P-B5","O-3-N-A1","O-3-N-A2","O-3-N-A3","O-3-N-A4","O-3-N-A5","O-3-N-B1","O-3-N-B2","O-3-N-B3","O-3-N-B4","O-3-N-B5","O-3-PR-A1","O-3-PR-A2","O-3-PR-A3","O-3-PR-A4","O-3-PR-A5","O-3-PR-B1","O-3-PR-B2","O-3-PR-B3","O-3-PR-B4","O-3-PR-B5","O-4-S-A1","O-4-S-A2","O-4-S-A3","O-4-S-A5","O-4-S-B1","O-4-S-B2","O-4-S-B3","O-4-S-B4","O-4-S-B5","O-4-D-A1","O-4-D-A2","O-4-D-A3","O-4-D-A4","O-4-D-A5","O-4-D-B1","O-4-D-B2","O-4-D-B3","O-4-D-B4","O-4-W-A1","O-4-W-A2","O-4-W-A3","O-4-W-A4","O-4-W-A5","O-4-W-B1","O-4-W-B3","O-4-W-B4","O-4-W-B5","V2-PAL-01","V2-PAL-02","V2-NUN-01","V2-NUN-02","V2-PRI-01","V2-PRI-02","V2-SHA-01","V2-SHA-02","V2-DRU-01","V2-DRU-02","V2-WAR-01","V2-WAR-02","R-PAL-A","R-PAL-B","R-PAL-C","R-PAL-D","R-PAL-E","R-NUN-A","R-NUN-B","R-NUN-C","R-NUN-D","R-NUN-E","R-PRI-A","R-PRI-B","R-PRI-C","R-PRI-D","R-PRI-E","R-SHA-A","R-SHA-B","R-SHA-C","R-SHA-D","R-SHA-E","R-DRU-A","R-DRU-B","R-DRU-C","R-DRU-D","R-DRU-E","R-WAR-A","R-WAR-B","R-WAR-C","R-WAR-D","R-WAR-E","O-2-G4","O-4-G2","O-4-G3","O-4-G5","O-5-BM-A3","O-5-BM-A4","O-5-BM-A5","O-5-BM-B4","O-5-NE-A3","O-5-NE-A5","O-5-NE-B4","O-5-DR-A3","O-5-DR-A5","O-5-DR-B2","O-5-DR-B4","O-5-DR-B5","V2-BEA-01","V2-BEA-02","V2-NEC-01","V2-NEC-02","V2-DRA-01","V2-DRA-02","R-G06","R-G08","R-G10","R-BEA-B","R-BEA-C","R-BEA-D","R-BEA-E","R-NEC-B","R-NEC-C","R-NEC-D","R-NEC-E","R-DRA-B","R-DRA-C","R-DRA-D","R-DRA-E","R-E02","R-E03","R-E05","R-E06","R-E07","R-E08","R-E10","R-E11"]
var nodes: Dictionary = {}
var gates: Dictionary = {}
var effects: Dictionary = {}
var gateway_stages: Array
var gateway_costs: Array
var design: Dictionary = {}
# Cache is enabled only during a synchronous physics tick. External editing and tests remain live.
var tick_active = false
var cached_ids: Array = []
var cached_owned: Dictionary = {}
var sum_cache: Dictionary = {}
var special_cache: Dictionary = {}
var cache_valid = false

func begin_tick(g):
	var ids = g._active_upgrade_ids()
	if not cache_valid or ids!=cached_ids:
		cached_ids = ids
		cached_owned.clear()
		for id in ids:
			cached_owned[id] = true
		sum_cache.clear()
		special_cache.clear()
		cache_valid = true
	tick_active = true

func end_tick():
	tick_active = false

func setup(catalog: Dictionary):
	design = catalog.get("design",{})
	effects = catalog.skills.supported
	gateway_stages = catalog.skills.gateways.stages
	gateway_costs = catalog.balance.skill.tierGatewayUP
	for section in ["ordinary","legacy"]:
		for n in catalog.skills[section]:
			nodes[n.id] = n
	for i in range(catalog.skills.heroes.size()):
		var hero = catalog.skills.heroes[i]
		var tier = int(floor(i/3.0))+1
		var id = "T%d-%s-GATE"%[tier,catalog.skills.codes[i]]
		gates[id] = {"hero":hero,"tier":tier,"goal":int(catalog.skills.gateGoals[hero])}

func supported(id: String) -> bool:
	return effects.has(id) and (str(effects[id].kind) in KINDS or (id in COMBAT and str(effects[id].kind) != "pending"))

func tier_open(g,tier: int) -> bool:
	return tier == 1 or tier in g.gateways

func has(g,id: String) -> bool:
	if id == "ROOT":
		return true
	if id.begins_with("P>="):
		return g.prestige >= int(id.substr(3))
	if gates.has(id):
		var gate: Dictionary = gates[id]
		return tier_open(g,gate.tier) and int(g.class_kills.get(gate.hero,0)) >= gate.goal
	if id.begins_with("T"):
		var parts = id.split("-")
		if parts.size() == 2:
			var tier = int(parts[0].substr(1))
			if tier < 1 or tier > 5:
				return false
			match parts[1]:
				"ROOT": return tier_open(g,tier)
				"M1": return tier_open(g,tier) and g.run_highest >= int(design.stageGoals[tier-1]) and g.run_kills >= int(design.killGoals[tier-1]) and has(g,"D-T%d-4"%tier)
				"EXIT": return g.run_highest == 10 if tier == 5 else tier_open(g,tier+1)
	return id in g.owned or id in g.legacy_owned

func requirements(g,expression: String) -> bool:
	for token in expression.split(" + "):
		if token.begins_with("ANY(") and token.ends_with(")"):
			var any = false
			for option in token.substr(4,token.length()-5).split(","):
				if has(g,option):
					any = true
			if not any:
				return false
		elif not has(g,token):
			return false
	return true

func sum(g,kind: String,key = null) -> float:
	var token = [kind,key]
	if tick_active and sum_cache.has(token):
		return sum_cache[token]
	var result = 0.0
	var ids = cached_ids if tick_active else g._active_upgrade_ids()
	for id in ids:
		var entry: Dictionary = effects.get(id,{})
		if entry.get("kind","") == kind and (entry.get("key") == null or entry.get("key") == key):
			result += float(entry.amount)
	if tick_active:
		sum_cache[token] = result
	return result

func cost(g,id: String) -> int:
	if not nodes.has(id):
		return 0
	return int(nodes[id].cost) if id.begins_with("R-") else int(g.balance.skill.ordinaryCosts.get(id,nodes[id].cost))

func check(g,id: String) -> String:
	if not nodes.has(id):
		return "Unknown"
	if has(g,id):
		return "Owned"
	if not supported(id):
		return "Effect pending"
	if not requirements(g,str(nodes[id].prerequisites)):
		return "Requires "+str(nodes[id].prerequisites)
	if (g.shards if id.begins_with("R-") else g.renown) < cost(g,id):
		return "Insufficient currency"
	if not g._can_edit_progress() or (id.begins_with("R-") and g._endless_active()):
		return "Preparation before purchases only"
	return ""

func gateway_cost(g,tier: int) -> int:
	return 0

func can_gateway(g,tier: int) -> bool:
	return tier >= 1 and tier <= 4 and g._can_edit_progress() and has(g,"T%d-M1"%tier) and not tier_open(g,tier+1)

func base(g,original: Dictionary) -> Dictionary:
	var out = original.duplicate(true)
	for field in ["hp","damage","speed","walk"]:
		var kind = "rate" if field == "speed" else field
		out[field] = float(original[field])*(1.0+sum(g,kind,original.id))
	return out

func special(g,id: String) -> Dictionary:
	if tick_active and special_cache.has(id):
		return special_cache[id]
	var spec: Dictionary = g.balance.abilities[id].duplicate(true)
	var additive: Dictionary = {}
	var flat: Dictionary = {}
	var ids = cached_ids if tick_active else g._active_upgrade_ids()
	for node in ids:
		var x: Dictionary = effects.get(node,{})
		if x.get("key") != id:
			continue
		if x.get("kind") == "special":
			additive[x.field] = float(additive.get(x.field,0.0))+float(x.amount)
		elif x.get("kind") == "flatSpecial":
			flat[x.field] = float(flat.get(x.field,0.0))+float(x.amount)
	for field in additive:
		spec[field] = float(spec[field])*(1.0+float(additive[field]))
	for field in flat:
		spec[field] = float(spec[field])+float(flat[field])
	if id == "necromancer":
		spec.beamRampSeconds /= 1.0+sum(g,"rampRate",id)
	if tick_active:
		# Callers read tuning only; freeze to expose accidental mutation.
		spec.make_read_only()
		special_cache[id] = spec
	return spec
