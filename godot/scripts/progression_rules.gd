extends RefCounted
# Structural progression and verified effect registry from audit-v1.20.2.
const KINDS = ["slots","merchant","coins","fieldMedic","fullCharge","hp","damage","designHook","special","rate","chargeRate","flatSpecial","eliteBoss","smokeDamage","bearDamage","rampRate","summonRate","towerFlat","towerHP","towerRate","pierce","splash","twin","overload","spell","walk","diversity","combat","income","startingUP","scholarship","frugal","towerDamage"]
var nodes: Dictionary = {}
var gates: Dictionary = {}
var effects: Dictionary = {}
var gateway_stages: Array
var gateway_costs: Array
var design: Dictionary = {}
# Compile a stable attempt loadout; only rebuild when source arrays actually change.
# Directly edited developer fixtures remain supported.
var tick_active = false
var cached_ids: Array = []
var cached_owned: Dictionary = {}
var sum_cache: Dictionary = {}
var special_cache: Dictionary = {}
var cache_valid = false
var owned_snapshot: Array = []
var legacy_snapshot: Array = []
var test_snapshot: Array = []
var sandbox_snapshot = false
var rank_masks: Dictionary = {}
var rank_ids: Dictionary = {}
var prerequisite_groups: Dictionary = {}
var compile_count = 0

func begin_tick(g):
	if not cache_valid or owned_snapshot!=g.owned or legacy_snapshot!=g.legacy_owned or sandbox_snapshot!=g.sandbox or (g.sandbox and test_snapshot!=g.test_spell_nodes):
		owned_snapshot = g.owned.duplicate()
		legacy_snapshot = g.legacy_owned.duplicate()
		test_snapshot = g.test_spell_nodes.duplicate() if g.sandbox else []
		sandbox_snapshot = g.sandbox
		cached_ids = g._active_upgrade_ids()
		cached_owned.clear()
		rank_masks.clear()
		for id in cached_ids:
			cached_owned[id] = true
			var node: Dictionary = nodes.get(id,{})
			if node.has("hero") and node.has("rank"):
				rank_masks[node.hero] = int(rank_masks.get(node.hero,0)) | (1 << int(node.rank))
		sum_cache.clear()
		special_cache.clear()
		cache_valid = true
		compile_count += 1
	tick_active = true

func has_rank(g,hero: String,rank: int) -> bool:
	if rank<1 or rank>24:
		return false
	if tick_active:
		return (int(rank_masks.get(hero,0)) & (1 << rank))!=0
	var id = rank_ids.get(hero,{}).get(rank,"")
	return id!="" and g._owns(id)

func compile_requirements(expression: String) -> Array:
	if prerequisite_groups.has(expression):
		return prerequisite_groups[expression]
	var groups: Array = []
	for token in expression.split(" + "):
		if token.begins_with("ANY(") and token.ends_with(")"):
			groups.append(Array(token.substr(4,token.length()-5).split(",")))
		else:
			groups.append([token])
	prerequisite_groups[expression] = groups
	return groups

func end_tick():
	tick_active = false

func setup(catalog: Dictionary):
	cache_valid = false
	nodes.clear()
	gates.clear()
	rank_ids.clear()
	prerequisite_groups.clear()
	design = catalog.get("design",{})
	effects = catalog.skills.supported
	gateway_stages = catalog.skills.gateways.stages
	gateway_costs = catalog.balance.skill.tierGatewayUP
	for section in ["ordinary","legacy"]:
		for n in catalog.skills[section]:
			nodes[n.id] = n
			compile_requirements(str(n.prerequisites))
			if n.has("hero") and n.has("rank"):
				if not rank_ids.has(n.hero):
					rank_ids[n.hero] = {}
				rank_ids[n.hero][int(n.rank)] = n.id
	for i in range(catalog.skills.heroes.size()):
		var hero = catalog.skills.heroes[i]
		var tier = int(floor(i/3.0))+1
		var id = "T%d-%s-GATE"%[tier,catalog.skills.codes[i]]
		gates[id] = {"hero":hero,"tier":tier,"goal":int(catalog.skills.gateGoals[hero])}

func supported(id: String) -> bool:
	return effects.has(id) and str(effects[id].kind) in KINDS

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
	for group in compile_requirements(expression):
		var satisfied = false
		for option in group:
			if has(g,option):
				satisfied = true
				break
		if not satisfied:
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
