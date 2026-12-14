extends RefCounted
# Approved later design; transactions are isolated until Bounty Hunter and prices are reconciled.
const PRODUCTS = ["Golden Pack","Duo Pack","Mercenary Company","Phoenix Feather","Cursed Idol","Royal Guard","Blood Moon","Lucky Dice","Royal Loot Box","Shard Pouch"]
const TEST_PRICE = 1
var offers: Array = []
var sold: Array = []
var active = false
var returned = false
var units: Array = []
var modifiers: Array = []
var temporary_skins: Array = []
var preview_shards = 0
var phoenix_used = false
var tower_shield = 0.0

func reset():
	offers.clear()
	sold.clear()
	units.clear()
	modifiers.clear()
	temporary_skins.clear()
	preview_shards = 0
	phoenix_used = false
	tower_shield = 0.0
	active = false
	returned = false

func open_preview(rng: RandomNumberGenerator,duo_unlocked: bool = false) -> bool:
	if active or returned:
		return false
	var pool = PRODUCTS.duplicate()
	# Duo requires a separately approved combined-unit implementation.
	pool.erase("Duo Pack")
	while offers.size() < 3:
		var index = rng.randi_range(0,pool.size()-1)
		offers.append(pool.pop_at(index))
	active = true
	return true

func return_to_normal() -> bool:
	if not active:
		return false
	active = false
	returned = true
	return true

func owns(product: String) -> bool:
	return product in modifiers

func buy_test(g,index: int,tier: int) -> bool:
	if not g.sandbox or not g.test_merchant or g.mode != "prep" or not active or index < 0 or index >= offers.size() or index in sold or g.coins < TEST_PRICE:
		return false
	var product = str(offers[index])
	if product == "Duo Pack" or not tier in g.merchant_rules.stock.tiers:
		return false
	g.coins -= TEST_PRICE
	sold.append(index)
	match product:
		"Golden Pack":
			units.append_array(g.merchant.packs[tier].pool)
		"Mercenary Company":
			var pool: Array = []
			for t in g.merchant_rules.stock.tiers:
				pool.append_array(g.merchant.packs[t].pool)
			var id = pool[g.rng.randi_range(0,pool.size()-1)]
			for i in range(5):
				units.append(id)
		"Shard Pouch":
			preview_shards += g.rng.randi_range(1,3)
		"Royal Loot Box":
			var pool: Array = []
			for id in g.merchant.packs[tier].pool:
				pool.append_array(g.campaign.skin_pool(g,false,id))
			# Test weights only; final odds have not been approved.
			var skin = g.campaign.pick_skin(g,pool,[40,40,20])
			if not skin.is_empty() and not skin.id in temporary_skins:
				temporary_skins.append(skin.id)
		_:
			modifiers.append(product)
	return true

func apply_hero(g,base: Dictionary) -> Dictionary:
	var out = base.duplicate(true)
	if owns("Lucky Dice") or not temporary_skins.is_empty():
		var pool = g.campaign.skin_pool(g,true,base.id)
		for s in g.campaign.skin_pool(g,false,base.id):
			if s.id in temporary_skins and not pool.any(func(a): return a.id == s.id):
				pool.append(s)
		# Test weights only; final Lucky Dice odds have not been approved.
		var skin = g.campaign.pick_skin(g,pool,[60,30,10] if owns("Lucky Dice") else [75,20,5])
		if not skin.is_empty():
			out.hp *= float(skin.multiplier)
			out.damage *= float(skin.multiplier)
			out.skin_multiplier = skin.multiplier
			if skin.color != "":
				out.color = skin.color
	if owns("Cursed Idol"):
		out.hp *= 0.5
		out.damage *= 2.0
	return out

func revive(h: Dictionary) -> bool:
	if not owns("Phoenix Feather") or phoenix_used or h.summon != "" or h.hp > 0:
		return false
	phoenix_used = true
	h.hp = float(h.base.hp)
	return true

func begin(tower_max: float):
	tower_shield = tower_max*0.5 if owns("Royal Guard") else 0.0

func absorb(amount: float) -> float:
	var absorbed = minf(tower_shield,maxf(0.0,amount))
	tower_shield -= absorbed
	return amount-absorbed
