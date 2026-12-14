extends RefCounted
# v1.21 earned initial shop. Product prices and improved rarity odds are prototype estimates.
const PRODUCTS = ["Golden Pack","Duo Pack","Mercenary Company","Phoenix Feather","Cursed Idol","Royal Guard","Blood Moon","Lucky Dice","Royal Loot Box","Shard Pouch"]
const TEST_PRICE = 1
const PRICES = {"Mercenary Company":9,"Phoenix Feather":2,"Cursed Idol":3,"Royal Guard":3,"Blood Moon":3,"Lucky Dice":2,"Royal Loot Box":4,"Shard Pouch":4}
var offers: Array = []
var sold: Array = []
var active = false
var returned = false
var units: Array = []
var modifiers: Array = []
var temporary_skins: Array = []
var preview_shards = 0
var royal_boxes = 0
var phoenix_used = false
var tower_shield = 0.0

func reset():
	offers.clear()
	sold.clear()
	units.clear()
	modifiers.clear()
	temporary_skins.clear()
	preview_shards = 0
	royal_boxes = 0
	phoenix_used = false
	tower_shield = 0.0
	active = false
	returned = false

func open_preview(rng: RandomNumberGenerator,duo_unlocked: bool = false) -> bool:
	if active or returned:
		return false
	var pool = PRODUCTS.duplicate()
	# User has not finalized pair definitions or their node links.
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

func price(g,index: int,tier: int) -> int:
	if index<0 or index>=offers.size():
		return 9999
	if g.sandbox:
		return TEST_PRICE
	var product = str(offers[index])
	if product=="Golden Pack":
		if tier<0 or tier>=g.merchant.packs.size():
			return 9999
		return int(g.merchant.packs[tier].price)*3
	return int(PRICES.get(product,9999))

func can_buy(g,index: int,tier: int) -> bool:
	if g.mode!="prep" or not active or index<0 or index>=offers.size() or index in sold:
		return false
	if g.sandbox and not g.test_merchant:
		return false
	var product = str(offers[index])
	if product=="Duo Pack":
		return false
	if product=="Golden Pack" and not tier in g.merchant_rules.stock.tiers:
		return false
	if product=="Royal Loot Box" and not g.sandbox:
		if g.prestige<3:
			return false
		var missing = g.campaign.skin_pool(g,false).filter(func(s): return not s.id in g.owned_skins)
		if missing.is_empty():
			return false
	var cost = price(g,index,tier)
	if g.coins<cost:
		return false
	if product not in ["Golden Pack","Mercenary Company"] and g.queue.is_empty() and not g.merchant_rules.has_affordable_unit(g.coins-cost):
		return false
	return true

func buy_product(g,index: int,tier: int) -> bool:
	if not can_buy(g,index,tier):
		return false
	var product = str(offers[index])
	g.coins -= price(g,index,tier)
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
			if g.sandbox:
				var pool: Array = []
				for id in g.merchant.packs[clampi(tier,0,4)].pool:
					pool.append_array(g.campaign.skin_pool(g,false,id))
				var skin = g.campaign.pick_skin(g,pool,[40,40,20])
				if not skin.is_empty() and not skin.id in temporary_skins:
					temporary_skins.append(skin.id)
			else:
				royal_boxes += 1
		_:
			modifiers.append(product)
	return true

func commit_rewards(g):
	if g.sandbox:
		return
	g.shards = round((g.shards+preview_shards)*100.0)/100.0
	preview_shards = 0
	for i in range(royal_boxes):
		var pool = g.campaign.skin_pool(g,false)
		var missing = pool.filter(func(s): return not s.id in g.owned_skins)
		if missing.is_empty():
			break
		var skin = g.campaign.pick_skin(g,missing if g.skin_streak>=3 else pool,[40,40,20])
		if skin.is_empty():
			continue
		if skin.id in g.owned_skins:
			g.shards = round((g.shards+0.05)*100.0)/100.0
			g.skin_streak = mini(3,g.skin_streak+1)
		else:
			g.owned_skins.append(skin.id)
			g.skin_streak = 0
	royal_boxes = 0

func apply_hero(g,base: Dictionary) -> Dictionary:
	var out = base.duplicate(true)
	if not g.sandbox or owns("Lucky Dice") or not temporary_skins.is_empty():
		var pool = g.campaign.skin_pool(g,true,base.id)
		for s in g.campaign.skin_pool(g,false,base.id):
			if s.id in temporary_skins and not pool.any(func(a): return a.id == s.id):
				pool.append(s)
		var skin = g.campaign.pick_skin(g,pool,[60,30,10] if owns("Lucky Dice") else [75,20,5])
		if not skin.is_empty():
			out.hp *= float(skin.multiplier)
			out.damage *= float(skin.multiplier)
			out.skin_multiplier = skin.multiplier
			out.skin = skin.id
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

func snapshot() -> Dictionary:
	return {"offers":offers.duplicate(),"sold":sold.duplicate(),"active":active,"returned":returned,"units":units.duplicate(),"modifiers":modifiers.duplicate(),"preview_shards":preview_shards,"royal_boxes":royal_boxes}

func restore(data: Dictionary):
	reset()
	if data.is_empty():
		return
	offers = data.get("offers",[]).filter(func(p): return p in PRODUCTS and p!="Duo Pack")
	sold = data.get("sold",[]).filter(func(i): return int(i)>=0 and int(i)<offers.size()).map(func(i): return int(i))
	active = bool(data.get("active",false)) and offers.size()==3
	returned = bool(data.get("returned",false))
	units = data.get("units",[])
	modifiers = data.get("modifiers",[]).filter(func(p): return p in PRODUCTS)
	preview_shards = clampi(int(data.get("preview_shards",0)),0,3)
	royal_boxes = clampi(int(data.get("royal_boxes",0)),0,1)
