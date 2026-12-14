extends RefCounted
# Audit merchant rules. Randomness is injected through the game's RNG.
const WEIGHTS = {"standard":47,"individual":22,"double":7,"triple":4,"box":15,"mixed":5}
const UNLOCK = {"double":"D-T4-3","triple":"D-T4-3","box":"D-T2-4","mixed":"R-M16"}
const OFFSETS = {"Common":-1,"Uncommon":0,"Rare":0,"Epic":1,"Legendary":2}
var data: Dictionary
var rng: RandomNumberGenerator
var stock: Dictionary = {}
var hero: Dictionary = {}

func setup(catalog: Dictionary,random: RandomNumberGenerator):
	data = catalog
	rng = random
	for h in data.heroes:
		hero[h.id] = h

func pick(items: Array,weights: Array):
	var total = 0.0
	for weight in weights:
		total += float(weight)
	var roll = rng.randf()*total
	for i in range(items.size()):
		roll -= float(weights[i])
		if roll < 0:
			return items[i]
	return items.back()

func eligible_tiers(kind: String) -> Array:
	if kind == "standard":
		return stock.tiers.duplicate()
	if kind == "golden" or (kind != "individual" and (not UNLOCK.has(kind) or not UNLOCK[kind] in stock.flags)):
		return []
	if kind == "mixed":
		return stock.tiers.duplicate() if stock.tiers.size() >= 2 else []
	return stock.tiers.filter(func(t): return ("D-T%d-2"%(int(t)+1)) in stock.flags)

func allowed(kind: String) -> bool:
	return not eligible_tiers(kind).is_empty()

func individual_price(id: String) -> int:
	var h: Dictionary = hero[id]
	return maxi(1,int(data.packs[int(h.pack)].price)+int(OFFSETS[h.rarity]))

func offer(kind: String,tier: int,forced: String = "") -> Dictionary:
	if not tier in eligible_tiers(kind):
		return {}
	var p: Dictionary = data.packs[tier]
	var id = ""
	var other = -1
	if kind in ["individual","double","triple"]:
		id = forced if forced in p.pool else pick(p.pool,p.weights)
	if kind == "mixed":
		var choices = stock.tiers.filter(func(t): return t != tier)
		other = pick(choices,choices.map(func(t): return 1))
	var qty = 1 if kind in ["standard","individual"] else (2 if kind in ["double","mixed"] else 3)
	var cost = int(p.price)
	match kind:
		"individual": cost = individual_price(id)
		"double": cost = maxi(2,2*individual_price(id)-1)
		"triple": cost = maxi(3,3*individual_price(id)-1)
		"box": cost = int(ceil(float(p.price)*2.5))
		"golden": cost = 3*int(p.price)
		"mixed": cost += int(data.packs[other].price)-1
	return {"type":kind,"pack":tier,"other":other,"hero":id,"qty":qty,"list_price":cost,"discount":0,"sold":false,"anchor":"","reserved":false,"order":0}

func price(o: Dictionary) -> int:
	return maxi(int(o.qty),int(o.list_price)-maxi(int(o.discount),1 if o.type == "standard" and stock.first_discount and not stock.first_used else 0))

func label(o: Dictionary) -> String:
	var name = str(data.packs[int(o.pack)].name)
	match str(o.type):
		"standard": return name+" Pack"
		"box": return name+" Booster Box"
		"golden": return "Golden "+name
		"mixed": return name+" + "+str(data.packs[int(o.other)].name)
		_: return str(hero[o.hero].name)+(" ×"+str(o.qty) if o.qty>1 else " Contract")

func random_offer(advanced: bool = false) -> Dictionary:
	var cats: Array = []
	var weights: Array = []
	var transfer = 0
	for k in WEIGHTS:
		if not allowed(k):
			transfer += int(WEIGHTS[k])
		elif not advanced or k != "standard":
			cats.append(k)
			weights.append(WEIGHTS[k])
	if cats.is_empty():
		cats = ["standard"]
		weights = [1]
	if "standard" in cats:
		weights[cats.find("standard")] += transfer
	var kind = pick(cats,weights)
	var eligible = eligible_tiers(kind)
	var tier = pick(eligible,eligible.map(func(t): return t+1))
	return offer(kind,tier)

func discount(o: Dictionary):
	if o.type == "standard" and "R-M04" in stock.flags and rng.randf() < minf(0.45,0.15*stock.rerolls):
		o.discount = 1
	if o.type != "standard" and "R-M08" in stock.flags and rng.randf() < 0.2:
		o.discount = 1
	if o.type in ["box","golden","mixed"] and "R-M09" in stock.flags and not stock.bulk_used:
		o.discount = 1
		stock.bulk_used = true

func put(o: Dictionary,anchor: String):
	if stock.offers.size() < int(stock.capacity) and not o.is_empty():
		o.anchor = anchor
		stock.offers.append(o)

func roll(tiers: Array,slots: int,flags: Array,coins: int,commission: String = ""):
	var eligible: Array = [0]
	for tier in tiers:
		if int(tier) >= 0 and int(tier) < data.packs.size() and not int(tier) in eligible:
			eligible.append(int(tier))
	eligible.sort()
	stock = {"tiers":eligible,"flags":flags.duplicate(),"capacity":maxi(1,slots),"offers":[],"first_discount":"D-T4-4" in flags,"first_used":false,"bulk_used":false,"rerolls":0,"free":int("D-T1-4" in flags)+int("R-M02" in flags)+int("R-M05" in flags),"paid":2 if "R-M06" in flags else 0,"serial":0}
	var opening = 0
	if slots == 1:
		for tier in eligible:
			if price(offer("standard",tier)) <= coins:
				opening = tier
	put(offer("standard",opening),"single" if slots == 1 else "recruit")
	if eligible.size() > 1:
		put(offer("standard",eligible.back()),"newest")
	if "D-T5-3" in flags and hero.has(commission) and int(hero[commission].pack) in eligible_tiers("individual"):
		put(offer("individual",int(hero[commission].pack),commission),"commission")
	if "R-M19" in flags:
		var bulk = ["double","triple","box","mixed"].filter(func(k): return allowed(k))
		if not bulk.is_empty():
			var kind = pick(bulk,bulk.map(func(k): return WEIGHTS[k]))
			var tiers_for_kind = eligible_tiers(kind)
			put(offer(kind,pick(tiers_for_kind,tiers_for_kind.map(func(t): return t+1))),"curated")
		elif allowed("individual"):
			put(random_offer(true),"curated")
	if not stock.offers.any(func(o): return o.type != "standard") and ["individual","double","triple","box","mixed"].any(func(k): return allowed(k)):
		put(random_offer(true),"advanced")
	while stock.offers.size() < slots:
		stock.offers.append(random_offer())
	for o in stock.offers:
		discount(o)

func expand(slots: int):
	stock.capacity = maxi(int(stock.capacity),slots)
	while stock.offers.size() < slots:
		var o = random_offer()
		discount(o)
		stock.offers.append(o)

func alternatives(coins: int) -> Array:
	if stock.offers.size() != 1 or stock.offers[0].sold or stock.offers[0].reserved:
		return []
	var remaining = coins-(0 if stock.free > 0 else 1)
	return stock.tiers.filter(func(t): return t != stock.offers[0].pack and maxi(1,int(data.packs[t].price)-(1 if stock.first_discount and not stock.first_used else 0)) <= remaining)

func has_affordable_unit(coins: int) -> bool:
	return stock.offers.any(func(o): return not o.sold and price(o)<=coins)

func can_reroll(coins: int,require_unit: bool = true) -> bool:
	if not (stock.free > 0 or (stock.paid > 0 and coins > 0)):
		return false
	var single = alternatives(coins)
	var replaceable = stock.offers.any(func(o): return not o.sold and o.anchor == "" and not o.reserved)
	if not replaceable and single.is_empty():
		return false
	if require_unit and single.is_empty():
		var remaining = coins-(0 if stock.free>0 else 1)
		# A retained affordable offer guarantees that a player can still deploy.
		if not stock.offers.any(func(o): return not o.sold and (o.anchor!="" or o.reserved) and price(o)<=remaining):
			return false
	return true

func reroll(coins: int,require_unit: bool = true) -> int:
	if not can_reroll(coins,require_unit):
		return -1
	var single = alternatives(coins)
	if stock.free > 0:
		stock.free -= 1
	else:
		stock.paid -= 1
		coins -= 1
	stock.rerolls += 1
	if not single.is_empty():
		var o = offer("standard",pick(single,single.map(func(t): return t+1)))
		o.anchor = "single"
		discount(o)
		stock.offers[0] = o
	else:
		for i in range(stock.offers.size()):
			var old: Dictionary = stock.offers[i]
			if not old.sold and old.anchor == "" and not old.reserved:
				var o = random_offer()
				discount(o)
				stock.offers[i] = o
	return coins

func reserve(i: int) -> bool:
	if not "D-T2-3" in stock.flags or i < 0 or i >= stock.offers.size():
		return false
	var o: Dictionary = stock.offers[i]
	if o.sold or o.anchor != "":
		return false
	var next = not o.reserved
	for item in stock.offers:
		item.reserved = false
	o.reserved = next
	return true

func buy(i: int,coins: int) -> int:
	if i < 0 or i >= stock.offers.size() or stock.offers[i].sold:
		return -1
	var o: Dictionary = stock.offers[i]
	var cost = price(o)
	if coins < cost:
		return -1
	o.sold = true
	o.paid_price = cost
	stock.serial += 1
	o.order = stock.serial
	if o.type == "standard":
		stock.first_used = true
	return coins-cost

func draw(tier: int,pity: Array) -> String:
	var p: Dictionary = data.packs[tier]
	var id = p.rarest if int(pity[tier]) >= 7 else pick(p.pool,p.weights)
	pity[tier] = 0 if id == p.rarest else int(pity[tier])+1
	return id

func resolve(ledger: Array) -> Dictionary:
	var pity = ledger.duplicate()
	var units: Array = []
	var opens = [0,0,0,0,0]
	var hidden = false
	var sold = stock.offers.filter(func(o): return o.sold)
	sold.sort_custom(func(a,b): return a.order < b.order)
	for o in sold:
		var tier = int(o.pack)
		match str(o.type):
			"standard":
				units.append(draw(tier,pity))
				opens[tier] += 1
				if not hidden and tier > 0 and "R-M17" in stock.flags:
					hidden = true
					if rng.randf() < 0.25:
						units.append(draw(0,pity))
						opens[0] += 1
			"box":
				for i in range(3):
					units.append(draw(tier,pity))
					opens[tier] += 1
			"mixed":
				units.append(draw(tier,pity))
				units.append(draw(int(o.other),pity))
				opens[tier] += 1
				opens[int(o.other)] += 1
			"golden":
				units.append_array(data.packs[tier].pool)
				opens[tier] += 1
			_:
				for i in range(int(o.qty)):
					units.append(o.hero)
	return {"heroes":units,"pity":pity,"opens":opens}

func free_limit(flags: Array) -> int:
	return int("D-T1-4" in flags)+int("R-M02" in flags)+int("R-M05" in flags)

func paid_limit(flags: Array) -> int:
	return 2 if "R-M06" in flags else 0

func retain_usage(previous: Dictionary):
	if previous.is_empty():
		return
	var prev_flags: Array = previous.get("flags",[])
	var used_free = maxi(0,free_limit(prev_flags)-int(previous.get("free",0)))
	var used_paid = maxi(0,paid_limit(prev_flags)-int(previous.get("paid",0)))
	stock.free = maxi(0,free_limit(stock.flags)-used_free)
	stock.paid = maxi(0,paid_limit(stock.flags)-used_paid)
	stock.rerolls = int(previous.get("rerolls",0))
	stock.first_used = bool(previous.get("first_used",false))
	stock.bulk_used = bool(previous.get("bulk_used",false)) or stock.bulk_used
	# Preserve a held, still-eligible offer whenever a non-anchor slot exists.
	for old in previous.get("offers",[]):
		if not old.get("reserved",false) or old.get("sold",false) or not int(old.pack) in eligible_tiers(old.type):
			continue
		for i in range(stock.offers.size()):
			if stock.offers[i].anchor=="":
				stock.offers[i] = old.duplicate(true)
				break
		break

func set_commission(id: String):
	var index = -1
	for i in range(stock.offers.size()):
		if stock.offers[i].anchor=="commission":
			index = i
			break
	if index<0:
		for i in range(stock.offers.size()):
			var o = stock.offers[i]
			if o.anchor in ["","advanced","curated"] and not o.reserved and not o.sold:
				index = i
				break
	if index<0:
		return
	if hero.has(id) and int(hero[id].pack) in eligible_tiers("individual"):
		var o = offer("individual",int(hero[id].pack),id)
		o.anchor = "commission"
		stock.offers[index] = o
	elif stock.offers[index].anchor=="commission":
		# Removing a commission releases its anchor, without granting a free roll.
		stock.offers[index].anchor = ""
