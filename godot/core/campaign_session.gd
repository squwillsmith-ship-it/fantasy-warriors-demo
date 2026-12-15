extends RefCounted
# Scene-independent campaign session. The world owns authoritative state.

static func _prepare(g, persist: bool = true):
	g.hud_clock = 0.0
	g.enemy_index_active = false
	g.hero_index_active = false
	g.enemy_index.rebuild([])
	g.hero_index.rebuild([])
	g.mode = "prep"
	if g._endless_active():
		g.stage = int(g.campaign.wave(g.endless_wave).family)
	g.paused = false
	g.prep_bonus = 0 if g.sandbox else g.pending_bounty
	if not g.sandbox:
		g.pending_bounty = 0
	g.coins = g._coin_cap()+g.prep_bonus
	g.slots_left = g._slot_cap()
	g.tower_hp = g._tower_max()
	g.queue.clear()
	g.heroes.clear()
	g.enemies.clear()
	g.entity_registry.clear()
	g.shots.clear()
	g.traps.clear()
	g.hazards.clear()
	g.pending_hits.clear()
	g.hit_scheduler.invalidate()
	g.totems.clear()
	g.boss_rules.reset()
	g.actions.reset()
	g.tower_cycles = 0
	g.boss_reward_pending = false
	g.enemy_zones.clear()
	g.wave_plan.clear()
	g.next_uid = 1
	g.necro_round_robin = 0
	g.elapsed = 0.0
	g.spawned = 0
	g.kills = 0
	g.earned = 0
	g.boss_spawned = false
	g.boss_wait = 0.0
	g.faction_spawned = 0
	g.faction_eligible = false
	g.scheduled_kills = 0
	g.black_market.reset()
	g.design_rules.reset()
	g.bounty_earned = 0
	g._roll_shop()
	if not g.sandbox and g.black_pending:
		g.black_market.open_preview(g.rng)
		g.black_pending = false
	if not g.sandbox and g.pending_theft > 0:
		var floor_price = g.merchant_rules.price(g.merchant_rules.stock.offers[0])
		g.coins -= mini(g.pending_theft,maxi(0,g.coins-floor_price))
		g.pending_theft = 0
	g.last_message = "Purchase offers or queue test heroes."
	if persist:
		g._save_progress()
	g._refresh()

static func _start_or_continue(g):
	if g.mode == "won" or g.mode == "lost":
		if g.mode == "won" and not g.sandbox and not g._endless_active() and not g.campaign_complete and g.stage < 10:
			g.stage += 1
		g._prepare()
		return
	if g.mode != "prep" or g.queue.is_empty() or (g.campaign_complete and not g.sandbox and not g._endless_active()):
		return
	var deployed = g.queue.filter(func(id): return id != "offer" and id != "black")
	deployed.append_array(g.black_market.units)
	g.black_market.begin(g._tower_max())
	if not g.sandbox:
		g.black_market.commit_rewards(g)
	var result = g.merchant_rules.resolve([0,0,0,0,0] if g.sandbox else g.pity_ledger)
	deployed.append_array(result.heroes)
	if not g.sandbox:
		g.pity_ledger = result.pity
		for i in range(5):
			g.pack_opens[i] += result.opens[i]
	for i in range(deployed.size()):
		var id = g._draw_pack() if deployed[i] == "pack" else deployed[i]
		if not g.heroes_by_id.has(id):
			continue
		if not g.sandbox and not id in g.discovered_heroes:
			g.discovered_heroes.append(id)
		var base: Dictionary = g.progression.base(g,g.heroes_by_id[id])
		base = g.black_market.apply_hero(g,base)
		var angle = TAU * float(i) / float(deployed.size())
		g.heroes.append(g._new_actor(base,Vector2.from_angle(angle)*g.rng.randf_range(1.8,7.2)))
	g.design_rules.start_eggs(g)
	var protected = false if g._endless_active() else (g.test_protected if g.sandbox else not g.stage in g.attempted_stages)
	g.wave_plan = g._plan_wave(g.stage,g._wave_slots(),g._effective_prestige(),protected)
	g.faction_eligible = g.campaign.invasion(g.stage,g._effective_prestige(),protected,g.endless_wave if g._endless_active() else 0)
	g.attempt_start_renown = g.renown
	g.attempt_start_coins = g.coins
	g.scheduled_kills = 0
	if not g.sandbox and not g.stage in g.attempted_stages:
		g.attempted_stages.append(g.stage)
	g.mode = "battle"
	g._save_progress()
	g.spawn_clock = 0.0
	g.shot_clock = g._tower_tuning().cooldown
	var names: PackedStringArray = []
	for h in g.heroes:
		names.append(str(h.base.name))
	g.last_message = "Deployed: " + ", ".join(names)
	g._refresh()

static func _finish(g, won: bool,resolved: bool = true):
	if g.mode != "battle":
		return
	g.mode = "won" if won else "lost"
	g.paused = false
	var topup = 0
	if resolved and not g.sandbox:
		var bonus = 0
		if won and not g._endless_active() and g._owns("R-E11"):
			bonus = mini(2,int(floor(g.attempt_start_coins/2.0)))
		var minimum = int(g.balance.economy.renownByStage[g.stage-1])*int(g.balance.economy.renownMinimumMultiplier)
		topup = maxi(0,minimum-g.earned-bonus)
		g.run_kills += g.scheduled_kills
		g.pending_bounty = g.bounty_earned
		g.black_pending = g.prestige>=3 and g.design_rules.has(g,"hunter",24) and g.bounty_earned>=g.design_rules.bounty_cap(g) and g.design_rules.bounty_cap(g)>0
		# Commit the entire result together, after stage and Endless updates.
		g.earned += bonus+topup
		g.renown += bonus+topup
	if not g.sandbox:
		if g._endless_active():
			g.endless_seconds += g.elapsed
			if won:
				g.endless_best = maxi(g.endless_best,g.endless_wave)
				g.endless_wave += 1
			else:
				g.endless_last = {"wave":g.endless_wave,"seconds":g.endless_seconds,"reason":"Tower defeated" if resolved else "Abandoned"}
				g.endless_wave = 0
				g.stage = 10
		elif won:
			if not g.stage in g.run_clears:
				g.run_clears.append(g.stage)
			g.run_highest = maxi(g.run_highest,g.stage)
			if g.stage == 10:
				g.campaign_complete = true
		g._save_progress()
	g.last_message = ("Stage cleared." if won else ("Attempt ended." if resolved else "Attempt abandoned."))+" Earned "+str(g.earned)+" Renown (including "+str(topup)+" top-up)."
	g._refresh()

static func _prestige_now(g):
	if not g._can_edit_progress() or g.run_highest == 0:
		return
	g.shards = round((g.shards+g._prestige_payout())*100.0)/100.0
	g.prestige += 1
	g.stage = 1
	g.run_highest = 0
	g.run_clears.clear()
	g.campaign_complete = false
	g.owned.clear()
	g.gateways.clear()
	for id in g.class_kills:
		g.class_kills[id] = 0
	g.renown = 2 if g._owns("R-E03") else 0
	g.run_kills = 0
	g.pending_bounty = 0
	g.prep_bonus = 0
	g.black_pending = false
	g.attempted_stages.clear()
	g.renown_carry = 0.0
	g.knowledge_remainder = 0
	g.pending_theft = 0
	g.pity_ledger = [0,0,0,0,0]
	g.pack_opens = [0,0,0,0,0]
	g.spell_loadout.clear()
	g.endless_wave = 0
	g.endless_seconds = 0.0
	g._prepare()
	g._save_progress()
	g.last_message = "Prestige %d started."%g.prestige
	g._refresh()
	if not g.simulation_mode and g.visual_events_enabled:
		g.visual_event.emit("prestige",Vector2.ZERO,{"prestige":g.prestige})

static func _toggle_endless(g):
	if not g._can_edit_progress() or not g.campaign_complete:
		return
	if g._endless_active():
		g.endless_last = {"wave":g.endless_wave,"seconds":g.endless_seconds,"reason":"Exited"}
		g.endless_wave = 0
		g.stage = 10
	else:
		g.endless_wave = 1
		g.endless_seconds = 0.0
	g._prepare()
	g._save_progress()

static func _open_skin_box(g):
	if not g._can_edit_progress() or g._endless_active():
		return
	var result = g.campaign.box(g)
	if result.is_empty():
		return
	g.last_message = "Skin box: "+str(result.skin.id)+(" (duplicate, 0.05 Shard refund)" if result.duplicate else " unlocked")
	g._save_progress()
	g._refresh()
	if not g.simulation_mode and g.visual_events_enabled:
		g.visual_event.emit("skin_box",Vector2.ZERO,{"skin":str(result.skin.id),"duplicate":bool(result.duplicate)})

static func _toggle_test(g, on: bool):
	if g.mode != "prep" or on==g.sandbox:
		return
	if on and not g.sandbox:
		g.campaign_stage_before_test = g.stage
		g.sandbox_preparation = g._preparation_snapshot()
	elif not on and g.sandbox:
		g.stage = g.campaign_stage_before_test
		g.test_spell_nodes.clear()
	g.sandbox = on
	if not on:
		g.test_merchant = false
	g.spell_loadout.clear()
	g._prepare(false)
	if not on:
		g._restore_preparation(g.sandbox_preparation)
		g._save_progress()

static func _toggle_test_magic(g, on: bool):
	if g.mode != "prep":
		return
	g.test_spell_nodes.clear()
	if on:
		for i in range(1,14):
			g.test_spell_nodes.append("O-SP%02d"%i)
		for i in range(1,11):
			g.test_spell_nodes.append("O-TW%02d"%i)
	g.spell_loadout.clear()
	if g.sandbox:
		g.tower_hp = g._tower_max()
	g._refresh()

static func _spell_pressed(g, key: String):
	if g.mode == "prep" and g.actions.known(g,key):
		if key in g.spell_loadout:
			g.spell_loadout.erase(key)
		else:
			var slots = 2 if g._owns("O-SP11") else 1
			if g.spell_loadout.size() >= slots:
				g.spell_loadout.pop_front()
			g.spell_loadout.append(key)
	elif g.mode == "battle":
		g.actions.arm(g,key)
	if g.mode=="prep":
		g._save_progress()
	g._refresh()

static func _test_stage_changed(g, index: int):
	if g.sandbox and g.mode == "prep":
		g.stage = index+1
		g._prepare()

static func _queue_test(g, id: String):
	if g.sandbox and g.mode == "prep":
		if not g.heroes_by_id.has(id):
			return
		g.queue.append(id)
		g.last_message = "Queued: " + str(g.queue)
		g._refresh()

static func _income_reward(g, amount: int):
	var total = float(amount)*(1.0+g._sum("income"))*(2.0 if g.black_market.owns("Blood Moon") else 1.0)+g.renown_carry
	var gain = int(floor(total+0.000001))
	if not g.sandbox:
		g.renown_carry = total-gain
	g._reward(gain)

static func _reward(g, amount: int):
	g.earned += amount
	if not g.sandbox:
		g.renown += amount
		g._save_progress()

static func _abandon(g):
	if g.mode == "battle":
		g._finish(false,false)

static func _toggle_pause(g):
	if g.mode == "battle":
		g.paused = not g.paused
		g._refresh()

static func _endless_active(g) -> bool:
	return g.endless_wave > 0 and not g.sandbox

static func _wave_slots(g) -> int:
	return int(g.campaign.wave(g.endless_wave).slots) if g._endless_active() else int(g._stage_data().slots)

static func _prestige_payout(g) -> int:
	return [3,3,4,4,5,6,8,10,13,15][clampi(g.run_highest-1,0,9)]

