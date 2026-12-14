extends RefCounted
# Scene-independent merchant service. The world owns authoritative state.

static func _merchant_enabled(g) -> bool:
	return (not g.sandbox or g.test_merchant) and not g.black_market.active

static func _black_preview_pressed(g):
	if g.mode != "prep":
		return
	if g.black_market.active:
		g.black_market.return_to_normal()
		g._save_progress()
	elif g.sandbox and g.test_merchant and g.queue.is_empty():
		g.black_market.open_preview(g.rng)
	g._refresh()

static func _black_buy(g, index: int,tier: int):
	var before = g.black_market.units.size()
	if g.black_market.buy_product(g,index,tier):
		if g.black_market.units.size() > before and not "black" in g.queue:
			g.queue.append("black")
		g.last_message = "Black Market purchase: "+str(g.black_market.offers[index])+"."
		g._save_progress()
		g._refresh()

static func _roll_shop(g):
	var flags = g.owned+g.legacy_owned
	var tiers: Array = [0]
	for tier in g.gateways:
		tiers.append(int(tier)-1)
	if g.sandbox and g.test_merchant:
		tiers = [0,1,2,3,4]
		for id in g.progression.nodes:
			if id.begins_with("D-T") or id.begins_with("R-M"):
				flags.append(id)
		g.coins = 30
	g.merchant_rules.roll(tiers,6 if g.sandbox and g.test_merchant else g._slot_cap(),flags,g.coins,g.commission)
	g._rebuild_shop()

static func _update_stock_after_progress(g, previous: Dictionary,id: String):
	# Combat upgrades must never refill a merchant or restore spent rerolls.
	var effect: Dictionary = g.progression.effects.get(id,{})
	if id=="gateway" or effect.get("kind") in ["slots","merchant"]:
		g._roll_shop()
		g.merchant_rules.retain_usage(previous)
	else:
		g.merchant_rules.stock.flags = g.owned+g.legacy_owned
		g._rebuild_shop()

static func _toggle_merchant_test(g, on: bool):
	if g.mode != "prep":
		return
	g.test_merchant = on
	if g.sandbox:
		g._prepare()

static func _buy_pack(g):
	g._buy_offer(0)

static func _buy_offer(g, i: int):
	if g.mode != "prep" or not g._merchant_enabled() or (g.campaign_complete and not g.sandbox and not g._endless_active()):
		return
	var remaining = g.merchant_rules.buy(i,g.coins)
	if remaining < 0:
		return
	g.coins = remaining
	g.slots_left = g.merchant_rules.stock.offers.filter(func(o): return not o.sold).size()
	g.queue.append("offer")
	g.last_message = g.merchant_rules.label(g.merchant_rules.stock.offers[i])+" purchased."
	g._save_progress()
	g._refresh()

static func _reserve_offer(g, i: int):
	if g.mode == "prep" and g._merchant_enabled():
		g.merchant_rules.reserve(i)
		g._save_progress()
		g._refresh()

static func _reroll_shop(g):
	if g.mode != "prep":
		return
	if g.black_market.active:
		g._black_preview_pressed()
		return
	if not g._merchant_enabled():
		return
	var remaining = g.merchant_rules.reroll(g.coins,g.queue.is_empty())
	if remaining >= 0:
		g.coins = remaining
		g.last_message = "Unsold, unreserved stock rerolled."
		g._save_progress()
		g._refresh()

static func _commission_changed(g, selected: String):
	if not g._can_edit_progress() or not g._owns("D-T5-3"):
		return
	if selected==g.commission:
		return
	g.commission = selected
	g.merchant_rules.set_commission(g.commission)
	g._rebuild_shop()
	g._save_progress()
	g._refresh()

static func _draw_pack(g) -> String:
	var pack: Dictionary = g.merchant.packs[0]
	var roll = g.rng.randf()
	for i in range(pack.pool.size()):
		roll -= float(pack.weights[i])
		if roll <= 0.0:
			return pack.pool[i]
	return pack.pool.back()

