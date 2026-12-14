extends RefCounted
# Scene-independent progression service. The world owns authoritative state.

static func _skill_node(g, id: String) -> Dictionary:
	for n in g.catalog.skills.ordinary:
		if n.id == id:
			return n
	return {}

static func _cost(g, node: Dictionary) -> int:
	return int(g.balance.skill.ordinaryCosts.get(node.id,node.cost))

static func _active_upgrade_ids(g) -> Array:
	var result = g.owned+g.legacy_owned
	if g.sandbox:
		for id in g.test_spell_nodes:
			if not id in result:
				result.append(id)
	return result

static func _sum(g, kind: String,key = null) -> float:
	return g.progression.sum(g,kind,key)

static func _can_edit_progress(g) -> bool:
	return not g.sandbox and g.mode == "prep" and g.queue.is_empty() and g.black_market.sold.is_empty()

static func _coin_cap(g) -> int:
	var cap = int(g.balance.economy.startingCoinMax)+int(g._sum("coins"))
	for id in g.progression.gates:
		if g.progression.has(g,id):
			cap += int(g.balance.economy.coinsPerClassGate)
	for tier in range(1,6):
		if g.progression.tier_open(g,tier) and g._owns("D-T%d-4"%tier) and g.run_kills >= int(g.catalog.design.killGoals[tier-1]):
			cap += 2
	return cap

static func _slot_cap(g) -> int:
	return int(g.balance.economy.startingShopSlots)+int(g._sum("slots"))+int(g._owns("R-M01"))+int(g._owns("R-M18"))

static func _purchase(g, id: String):
	var reason = g.progression.check(g,id)
	if reason != "":
		g.last_message = reason
		g._refresh()
		return
	var cost = g.progression.cost(g,id)
	var previous_cap = g._coin_cap()
	var previous_stock = g.merchant_rules.stock.duplicate(true)
	if id.begins_with("R-"):
		g.shards -= cost
		g.legacy_owned.append(id)
	else:
		g.renown -= cost
		g.owned.append(id)
	g.coins += g._coin_cap()-previous_cap
	g.tower_hp = g._tower_max()
	g._update_stock_after_progress(previous_stock,id)
	g._save_progress()
	g.last_message = "Unlocked "+str(g.progression.nodes[id].name)
	g._refresh()
	g._refresh_tree()

static func _open_gateway(g, tier: int):
	if not g.progression.can_gateway(g,tier):
		return
	var previous_cap = g._coin_cap()
	var previous_stock = g.merchant_rules.stock.duplicate(true)
	g.renown -= g.progression.gateway_cost(g,tier)
	g.gateways.append(tier+1)
	g.coins += g._coin_cap()-previous_cap
	g._update_stock_after_progress(previous_stock,"gateway")
	g._save_progress()
	g.last_message = "Unlocked "+str(g.merchant.packs[tier].name)+" Pack"
	g._refresh()
	g._refresh_tree()

static func _owns(g, id: String) -> bool:
	if g.progression.tick_active:
		return g.progression.cached_owned.has(id)
	return id in g.owned or id in g.legacy_owned or (g.sandbox and id in g.test_spell_nodes)

static func _tower_max(g) -> float:
	return float(g.balance.economy.startingTowerHP)*(1.0+g._sum("towerHP"))

static func _tower_tuning(g) -> Dictionary:
	return {"damage":float(g.balance.towerFire.damage)*(1.0+g._sum("towerDamage"))+g._sum("towerFlat"),"cooldown":float(g.balance.towerFire.cooldownSeconds)/(1.0+g._sum("towerRate")),"pierce":int(g._sum("pierce")),"splash":g._sum("splash"),"twin":g._sum("twin"),"overload":g._sum("overload") > 0}

