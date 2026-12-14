extends RefCounted
# Later approved design, not present in audit-v1.20.2.
# Prices, rarity and cross-system effects are intentionally not invented.
const PRODUCTS = ["Golden Pack","Duo Pack","Mercenary Company","Phoenix Feather","Cursed Idol","Royal Guard","Blood Moon","Lucky Dice","Royal Loot Box","Shard Pouch"]
var offers: Array = []
var active = false
var returned = false

func reset():
	offers.clear()
	active = false
	returned = false

func open_preview(rng: RandomNumberGenerator,duo_unlocked: bool = false) -> bool:
	if active or returned:
		return false
	var pool = PRODUCTS.duplicate()
	if not duo_unlocked:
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
	offers.clear()
	return true
