extends RefCounted
# Scene-independent profile service. The world owns authoritative state.

static func _load_progress(g):
	if g.verification_mode:
		return
	var saved = g.save_io.read(g.save_path)
	if saved is Dictionary and saved.get("schema", 0) == 1:
		g.stage = clampi(int(saved.get("stage", 1)), 1, 10)
		g.renown = maxi(0, int(saved.get("renown", 0)))
		for id in saved.get("owned", []):
			if g.progression.nodes.has(id) and not str(id).begins_with("R-") and g.progression.supported(id) and not id in g.owned:
				g.owned.append(id)
		var counts = saved.get("class_kills", {})
		if counts is Dictionary:
			for id in g.heroes_by_id:
				g.class_kills[id] = maxi(0,int(counts.get(id,0)))
		g.campaign_complete = bool(saved.get("campaign_complete",false))
		g.run_highest = clampi(int(saved.get("run_highest",10 if g.campaign_complete else g.stage-1)),0,10)
		g.prestige = maxi(0,int(saved.get("prestige",0)))
		g.shards = maxf(0.0,float(saved.get("shards",0)))
		g.knowledge_remainder = clampi(int(saved.get("knowledge_remainder",0)),0,14)
		g.renown_carry = clampf(float(saved.get("renown_carry",0)),0,0.999999)
		g.run_clears = saved.get("run_clears",[])
		g.discovered_heroes = saved.get("discovered_heroes",[]).filter(func(id): return g.heroes_by_id.has(id))
		g.owned_skins = saved.get("owned_skins",[])
		g.skin_streak = clampi(int(saved.get("skin_streak",0)),0,3)
		g.endless_wave = maxi(0,int(saved.get("endless_wave",0)))
		g.endless_best = maxi(0,int(saved.get("endless_best",0)))
		g.endless_seconds = maxf(0,float(saved.get("endless_seconds",0)))
		g.endless_last = saved.get("endless_last",{})
		g.pending_theft = maxi(0,int(saved.get("pending_theft",0)))
		g.run_kills = maxi(0,int(saved.get("run_kills",0)))
		g.pending_bounty = clampi(int(saved.get("pending_bounty",0)),0,4)
		g.black_pending = bool(saved.get("black_pending",false))
		g.commission = str(saved.get("commission",""))
		g.saved_preparation = saved.get("preparation",{})
		for key in saved.get("spell_loadout",[]):
			if g.actions.SPELLS.has(key) and not key in g.spell_loadout:
				g.spell_loadout.append(key)
		if saved.get("endless_battle",false):
			g.endless_last = {"wave":g.endless_wave,"seconds":g.endless_seconds,"reason":"Abandoned on reload"}
			g.endless_wave = 0
			g.stage = 10
		for tier in saved.get("gateways",[]):
			if int(tier) >= 2 and int(tier) <= 5 and not int(tier) in g.gateways:
				g.gateways.append(int(tier))
		for id in saved.get("legacy_owned",[]):
			if str(id).begins_with("R-") and g.progression.nodes.has(id) and g.progression.supported(id) and not id in g.legacy_owned:
				g.legacy_owned.append(id)
		for i in range(5):
			g.pity_ledger[i] = clampi(int(saved.get("pity",[0,0,0,0,0])[i]),0,7) if saved.get("pity",[]).size() == 5 else 0
			g.pack_opens[i] = maxi(0,int(saved.get("pack_opens",[0,0,0,0,0])[i])) if saved.get("pack_opens",[]).size() == 5 else 0
		for value in saved.get("attempted_stages",[]):
			var family = int(value)
			if family >= 1 and family <= 10 and not family in g.attempted_stages:
				g.attempted_stages.append(family)

static func _save_progress(g):
	if g.sandbox or g.verification_mode:
		return
	if g.in_combat_tick:
		g.save_dirty = true
		return
	g._flush_progress()

static func _flush_progress(g,background: bool = false):
	g.save_dirty = false
	if g.sandbox or g.verification_mode:
		return
	var payload = {"schema": 1, "stage": mini(10,g.stage+1) if g.mode == "won" and not g.campaign_complete and not g._endless_active() else g.stage, "renown": g.renown,"owned":g.owned,"class_kills":g.class_kills,"campaign_complete":g.campaign_complete,"attempted_stages":g.attempted_stages,"pity":g.pity_ledger,"pack_opens":g.pack_opens,"gateways":g.gateways,"run_highest":g.run_highest,"prestige":g.prestige,"shards":g.shards,"legacy_owned":g.legacy_owned,"knowledge_remainder":g.knowledge_remainder,"renown_carry":g.renown_carry,"run_clears":g.run_clears,"discovered_heroes":g.discovered_heroes,"owned_skins":g.owned_skins,"skin_streak":g.skin_streak,"endless_wave":g.endless_wave,"endless_best":g.endless_best,"endless_seconds":g.endless_seconds,"endless_last":g.endless_last,"endless_battle":g._endless_active() and g.mode == "battle","pending_theft":g.pending_theft,"run_kills":g.run_kills,"pending_bounty":g.pending_bounty,"black_pending":g.black_pending,"preparation":g._preparation_snapshot(),"commission":g.commission,"spell_loadout":g.spell_loadout}
	var ok = g.save_io.submit(g.save_path,payload) if background and g.mode=="battle" else g.save_io.write(g.save_path,payload)
	if not ok:
		if not g.save_failed:
			push_warning("Campaign save could not be written. Previous valid save retained.")
		g.save_failed = true
	else:
		g.save_failed = false

static func _preparation_snapshot(g) -> Dictionary:
	if g.mode != "prep" or g.sandbox or g.merchant_rules.stock.is_empty():
		return {}
	return {"stage":g.stage,"prestige":g.prestige,"endless":g.endless_wave,"coins":g.coins,"bonus":g.prep_bonus,"stock":g.merchant_rules.stock.duplicate(true),"spell_loadout":g.spell_loadout.duplicate(),"black":g.black_market.snapshot()}

static func _restore_preparation(g, snapshot: Dictionary) -> bool:
	if snapshot.is_empty() or int(snapshot.get("stage",0)) != g.stage or int(snapshot.get("prestige",-1)) != g.prestige or int(snapshot.get("endless",-1)) != g.endless_wave:
		return false
	if not snapshot.get("stock",{}) is Dictionary or not snapshot.get("black",{}) is Dictionary or not snapshot.get("spell_loadout",[]) is Array:
		return false
	var black: Dictionary = snapshot.get("black",{})
	for key in ["offers","sold","units","modifiers"]:
		if black.has(key) and not black[key] is Array:
			return false
	for id in black.get("units",[]):
		if not g.heroes_by_id.has(id):
			return false
	var stock: Dictionary = snapshot.get("stock",{})
	if not stock.get("offers",[]) is Array:
		return false
	for key in ["tiers","flags","capacity","first_discount","first_used","bulk_used","rerolls","free","paid","serial"]:
		if not stock.has(key):
			return false
	var offers: Array = stock.get("offers",[])
	if not stock.tiers is Array or not stock.flags is Array:
		return false
	# JSON decodes numbers as floats; normalize before strict Array comparison.
	var restored_tiers = stock.tiers.map(func(t): return int(t))
	var expected_tiers = g.merchant_rules.stock.tiers.map(func(t): return int(t))
	if offers.size() != g._slot_cap() or restored_tiers != expected_tiers or stock.flags != g.merchant_rules.stock.flags:
		return false
	var saved_coins = int(snapshot.get("coins",-1))
	if saved_coins < 0 or saved_coins > g._coin_cap()+4:
		return false
	for o in offers:
		if not o is Dictionary:
			return false
		for key in ["type","pack","other","hero","qty","list_price","discount","sold","anchor","reserved","order"]:
			if not o.has(key):
				return false
		if not str(o.get("type","")) in ["standard","individual","double","triple","box","mixed"] or not int(o.get("pack",-1)) in restored_tiers or int(o.get("list_price",0)) < int(o.get("qty",1)):
			return false
		if o.get("sold",false) and int(o.get("order",0)) <= 0:
			return false
		if o.type=="mixed" and (not int(o.other) in restored_tiers or int(o.other)==int(o.pack)):
			return false
		if str(o.type) in ["individual","double","triple"] and not g.heroes_by_id.has(o.get("hero","")):
			return false
	var restored = stock.duplicate(true)
	restored.tiers = restored_tiers
	for key in ["capacity","rerolls","free","paid","serial"]:
		restored[key] = int(restored[key])
	for o in restored.offers:
		for key in ["pack","other","qty","list_price","discount","order"]:
			o[key] = int(o[key])
		if o.has("paid_price"):
			o.paid_price = int(o.paid_price)
	g.merchant_rules.stock = restored
	g.prep_bonus = clampi(int(snapshot.get("bonus",0)),0,4)
	g.black_market.restore(snapshot.get("black",{}))
	g.coins = saved_coins
	g.queue.clear()
	for o in offers:
		if o.sold:
			g.queue.append("offer")
	if not g.black_market.units.is_empty():
		g.queue.append("black")
	g.spell_loadout = snapshot.get("spell_loadout",[]).filter(func(key): return g.actions.SPELLS.has(key))
	g._rebuild_shop()
	g._refresh()
	return true

