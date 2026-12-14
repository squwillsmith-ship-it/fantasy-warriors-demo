extends SceneTree

var failures: Array = []

func _initialize():
	call_deferred("_run")

func check(condition: bool, description: String):
	if not condition:
		failures.append(description)
		push_error(description)

func _run():
	var game = load("res://main.tscn").instantiate()
	game.verification_mode = true
	root.add_child(game)
	game.set_physics_process(false)
	check(game.balance.heroes.size() == 15,"15 hero records")
	check(game.balance.stages.size() == 10,"10 stage records")
	check(game.merchant.packs.size() == 5,"5 pack records")
	check(game.catalog.skills.ordinary.size() == 228,"228 ordinary upgrade records")
	check(game.catalog.skills.legacy.size() == 120,"120 Legacy records")
	check(game.coins == 2 and game.slots_left == 1,"Initial merchant capacity")
	game._buy_pack()
	check(game.coins == 0 and game.queue.size() == 1,"Affordable opening offer")
	game._buy_pack()
	check(game.queue.size() == 1,"Finite stock")
	game._start_or_continue()
	check(game.mode == "battle" and game.heroes.size() == 1,"Deployment")
	game._physics_process(0.1)
	check(game.enemies.size() == 1,"First minion spawned")
	game._toggle_pause()
	var spawned_before = game.spawned
	game._physics_process(10.0)
	check(game.spawned == spawned_before,"Pause freezes simulation")
	game._toggle_pause()
	game._abandon()
	check(game.renown >= 5 and game.mode == "lost","Failed attempt grants progression")
	game._start_or_continue()
	var saved_renown = game.renown
	game._purchase("O-1-G1")
	check(game.slots_left == 2 and game.renown == saved_renown-5,"Shop expansion purchase")
	saved_renown = game.renown
	game._purchase("O-1-G1")
	check(game.renown == saved_renown,"No repeat purchase")
	game._toggle_test(true)
	game.hero_picker.select(2)
	game._queue_test()
	game._start_or_continue()
	check(game.heroes[0].base.id == "mage","Developer hero selection")
	game._abandon()
	check(game.renown == saved_renown,"Developer attempt does not award campaign currency")
	game._start_or_continue()
	game._toggle_test(false)
	check(not game.sandbox and game.stage == 1,"Developer mode exits without advancing campaign")
	# Direct deterministic ability fixtures exercise effects rather than only deployment.
	game._toggle_test(true)
	for id in ["hunter","barbarian","rogue","paladin","nun","priest"]:
		var index = 0
		for record in game.balance.heroes:
			if record.id == id:
				break
			index += 1
		game.hero_picker.select(index)
		game._queue_test()
	game._start_or_continue()
	game.heroes[0].p = Vector2(0,0)
	for h in game.heroes:
		h.p = Vector2(0,0)
	var hunter: Dictionary = game.heroes[0]
	var barbarian: Dictionary = game.heroes[1]
	var rogue: Dictionary = game.heroes[2]
	var paladin: Dictionary = game.heroes[3]
	var nun: Dictionary = game.heroes[4]
	var priest: Dictionary = game.heroes[5]
	game.enemies = [{"p":Vector2(1,0),"hp":1000.0,"max_hp":1000.0,"boss":false},{"p":Vector2(1,0.2),"hp":1000.0,"max_hp":1000.0,"boss":false}]
	var enemy: Dictionary = game.enemies[0]
	var second: Dictionary = game.enemies[1]
	game._basic_attack(hunter,enemy)
	var hp_after = float(enemy.hp)
	game._step_effects(0.5)
	check(is_equal_approx(float(enemy.hp),hp_after-float(hunter.base.damage)*0.25/6.0),"Hunter bleed tick")
	game._basic_attack(hunter,enemy)
	check(enemy.bleeds.size() == 1,"Hunter bleed refreshes instead of stacking")
	game._hero_special(hunter,10.0)
	check(game.traps.size() == 1 and is_equal_approx(game._slow_at(enemy.p),0.4),"Hunter tripwire slows")
	game._hero_special(barbarian,10.0)
	var secondary_hp = float(second.hp)
	game._basic_attack(barbarian,enemy)
	check(is_equal_approx(float(second.hp),secondary_hp-float(barbarian.base.damage)*0.7),"Barbarian cleave")
	check(is_equal_approx(float(barbarian.cd),1.0/(float(barbarian.base.speed)*1.5)),"Frenzy attack rate")
	game._hero_special(rogue,10.0)
	check(float(rogue.invisible_until) > game.elapsed,"Smoke bomb duration")
	for h in game.heroes:
		if h != rogue:
			h.p = Vector2(20,20)
	check(game._enemy_target(Vector2.ZERO).is_empty(),"Invisible rogue excluded from enemy acquisition")
	for h in game.heroes:
		h.p = Vector2.ZERO
	game._hero_special(paladin,12.0)
	var shield = float(hunter.shield)
	var hunter_hp = float(hunter.hp)
	game._hit_hero(hunter,shield*0.5)
	check(shield > 0 and is_equal_approx(float(hunter.hp),hunter_hp),"Aegis absorbs damage")
	game._basic_attack(paladin,enemy)
	check(game.hazards.size() == 1,"Paladin ground hazard")
	hunter.hp = float(hunter.base.hp)-3.0
	game._hero_special(nun,10.0)
	var before_heal = float(hunter.hp)
	game.elapsed += 0.5
	game._step_effects(0.5)
	check(is_equal_approx(float(hunter.hp),before_heal+0.75),"Sanctuary heals at configured interval")
	game._hero_special(priest,12.0)
	check(float(hunter.blessing_until) > game.elapsed,"Priest blessing")
	game._basic_attack(priest,enemy)
	check(game.pending_hits.size() == 3,"Priest delayed three-part attack")
	game.hazards.clear()
	for e in game.enemies:
		e.bleeds = []
		e.statuses = []
	var before_ray = float(enemy.hp)
	priest.hp = 0
	game.elapsed += 1.0
	game._step_effects(1.0)
	check(game.pending_hits.is_empty() and is_equal_approx(float(enemy.hp),before_ray),"Delayed ray cancels after caster death")
	# Occult/Mythic fixtures: full actor records with stable unique identities.
	game._abandon()
	game._start_or_continue()
	for index in range(9,15):
		game.hero_picker.select(index)
		game._queue_test()
	game._start_or_continue()
	for h in game.heroes:
		h.p = Vector2.ZERO
	var shaman: Dictionary = game.heroes[0]
	var druid: Dictionary = game.heroes[1]
	var warlock: Dictionary = game.heroes[2]
	var beast: Dictionary = game.heroes[3]
	var necro: Dictionary = game.heroes[4]
	var dragon: Dictionary = game.heroes[5]
	for i in range(3):
		game._spawn(false)
		game.enemies[i].p = Vector2(1.0+i*0.5,0.0)
		game.enemies[i].hp = 1000.0
		game.enemies[i].max_hp = 1000.0
	enemy = game.enemies[0]
	second = game.enemies[1]
	var initial_hp = float(second.hp)
	game._basic_attack(shaman,enemy)
	check(is_equal_approx(float(second.hp),initial_hp-float(shaman.base.damage)*0.6) and second.weak_until > game.elapsed,"Shaman splash and weakening")
	game._hero_special(shaman,10.0)
	check(game.totems.size() == 1 and not game._totem_target(enemy.p).is_empty(),"Totem attracts enemies")
	game._hero_special(shaman,10.0)
	check(game.totems.size() == 1,"Totem replacement")
	initial_hp = float(second.hp)
	game._basic_attack(druid,enemy)
	check(is_equal_approx(float(second.hp),initial_hp-float(druid.base.damage)*0.7),"Druid vine wave")
	game._hero_special(druid,12.0)
	var druid_hp = float(druid.hp)
	game._hit_hero(druid,4.0)
	check(is_equal_approx(float(druid.hp),druid_hp-3.4),"Bear form damage reduction")
	initial_hp = float(second.hp)
	game._basic_attack(druid,enemy)
	check(is_equal_approx(float(second.hp),initial_hp),"Bear uses single-target claw")
	game._basic_attack(warlock,enemy)
	check(enemy.doom_marks.size() == 1,"Warlock doom mark")
	warlock.hp = float(warlock.base.hp)-5.0
	var warlock_hp = float(warlock.hp)
	game._hero_special(warlock,10.0)
	check(is_equal_approx(float(warlock.hp),warlock_hp+4.0),"Life siphon heals half actual damage")
	enemy.hp = 0.0
	initial_hp = float(second.hp)
	game._on_enemy_death(enemy)
	check(is_equal_approx(float(second.hp),initial_hp-float(warlock.base.damage)*0.6),"Doom death explosion")
	check(game.heroes.filter(func(h): return h.summon == "undead" and h.hp > 0).size() == 1,"Necromancer raises a defeated enemy")
	for i in range(3):
		game._hero_special(beast,10.0)
	var dogs = game.heroes.filter(func(h): return h.summon == "hound" and h.hp > 0)
	check(dogs.size() == 2,"Hound cap evicts oldest")
	game._basic_attack(beast,second)
	check(second.beast_focus > game.elapsed and game._summon_target(dogs[0]) == second,"Hounds prioritize whip target")
	game._basic_attack(dogs[0],second)
	check(second.last_hero == "beastmaster","Summon damage credits owner class")
	var before_beam = float(second.hp)
	game._beam(necro,second,0.2)
	check(float(second.hp) < before_beam and necro.beam_target == second.uid,"Necromancer continuous beam")
	game._beam(necro,second,3.0)
	check(float(necro.beam_time) >= 3.0,"Beam ramps while sustained")
	game._beam(necro,game.enemies[2],0.2)
	check(is_equal_approx(float(necro.beam_time),0.2),"Beam ramp resets on retarget")
	initial_hp = float(second.hp)
	game._hero_special(dragon,12.0)
	check(is_equal_approx(float(second.hp),initial_hp-float(game.balance.abilities.dragonkin.breathDamage)),"Dragon breath cone damage")
	for i in range(8):
		game._on_enemy_death(enemy)
	check(game.heroes.filter(func(h): return h.summon == "undead" and h.hp > 0).size() == 6,"Undead owner cap")
	# The direct death fixtures bypass the main loop removal; clear them before expiry.
	game.enemies.clear()
	game.spawned = int(game._stage_data().slots)
	game.elapsed = 20.0
	game._physics_process(0.01)
	check(game.heroes.filter(func(h): return h.summon != "" and h.hp > 0).is_empty(),"Summons expire")
	check(game.totems.is_empty(),"Totems expire")
	# Encounter fixtures: exercise actual spawn/death/reward pathways.
	game._abandon()
	game.stage = 1
	game._start_or_continue()
	game.hero_picker.select(0)
	game._queue_test()
	game._start_or_continue()
	var plan = game._plan_wave(1,48,5,false)
	check(plan.count("elite") == 8 and plan.count("mutated") == 2,"Prestige elite and mutation quotas")
	check(game._plan_wave(1,48,5,true).count("basic") == 48,"Protected first attempt planner")
	var before_reward = game.earned
	var king = game._spawn(true)
	king.hp = float(king.max_hp)*0.5
	game._resolve_deaths()
	check(game.enemies.size() == 4 and game.boss_reward_pending and game.earned == before_reward,"King splits without premature reward")
	for child in game.enemies:
		child.hp = 0.0
	game._resolve_deaths()
	check(game.enemies.is_empty() and game.earned == before_reward,"Generated children award no Renown")
	game.boss_spawned = true
	game.spawned = int(game._stage_data().slots)
	game._physics_process(0.01)
	check(game.mode == "won" and game.earned == 10,"Split encounter pays one boss reward")
	game._start_or_continue()
	game.stage = 10
	game.hero_picker.select(0)
	game._queue_test()
	game._start_or_continue()
	var horror = game._spawn(true)
	check(is_equal_approx(float(horror.hp),390.0),"Horror phase one HP")
	horror.hp = 0.0
	game._resolve_deaths()
	check(horror.phase == 2 and is_equal_approx(float(horror.hp),455.0) and game.earned == 0,"Horror rebirth phase two")
	horror.hp = 0.0
	game._resolve_deaths()
	check(horror.phase == 3 and is_equal_approx(float(horror.hp),545.0) and game.earned == 0,"Horror rebirth phase three")
	horror.hp = 0.0
	game._resolve_deaths()
	check(game.enemies.is_empty() and game.earned == int(game.balance.economy.renownByStage[9])*int(game.balance.economy.renownBossMultiplier),"Horror final reward once")
	game.stage = 5
	var shield_enemy = game._spawn(false)
	var shield_hp = float(shield_enemy.hp)
	game._damage(shield_enemy,2.0,"knight")
	check(is_equal_approx(float(shield_enemy.hp),shield_hp) and not shield_enemy.first_shield,"Kobold first-hit shield")
	game._damage(shield_enemy,2.0,"knight")
	check(is_equal_approx(float(shield_enemy.hp),shield_hp-2.0),"Kobold shield consumed")
	game.stage = 8
	var wraith = game._spawn(false)
	var wraith_hp = float(wraith.hp)
	game._damage(wraith,2.0,"knight")
	check(is_equal_approx(float(wraith.hp),wraith_hp),"Wraith ethereal immunity")
	wraith.vulnerable_until = game.elapsed+1.0
	game._damage(wraith,2.0,"knight")
	check(is_equal_approx(float(wraith.hp),wraith_hp-2.0),"Wraith attack vulnerability")
	var pile = game._spawn(false,"elite")
	pile.hp = 0.0
	game._resolve_deaths()
	check(game.enemies.filter(func(e): return e.kind == "skeleton").size() == 3,"Bone pile spawns three skeletons")
	game.enemies.clear()
	game.stage = 2
	var plant = game._spawn(true)
	game.heroes[0].p = plant.p
	plant.next_signature = game.elapsed
	game.boss_rules.step(game,plant)
	check(float(game.heroes[0].root_until) > game.elapsed,"Plant boss root")
	game.enemies.clear()
	game.stage = 3
	var orc = game._spawn(true)
	game.heroes[0].hp = 100.0
	game.heroes[0].p = orc.p
	orc.next_signature = game.elapsed
	check(game.boss_rules.step(game,orc) and not orc.signature.is_empty(),"Orc warning before slam")
	game.elapsed += 1.2
	game.boss_rules.step(game,orc)
	check(is_equal_approx(float(game.heroes[0].hp),86.0),"Orc slam resolves after warning")
	# Additional campaign signatures with isolated, fully initialized state.
	game.enemies.clear()
	game.boss_rules.reset()
	var knight: Dictionary = game.heroes[0]
	knight.hp = 100.0
	knight.root_until = 0.0
	game.stage = 4
	var chief = game._spawn(true)
	chief.p = Vector2.ZERO
	knight.p = Vector2(1,0)
	chief.next_signature = game.elapsed
	game.boss_rules.step(game,chief)
	check(is_equal_approx(float(knight.hp),88.0),"Bandit boss chain first hit")
	game.enemies.clear()
	game.stage = 5
	var dragon_boss = game._spawn(true)
	dragon_boss.p = Vector2.ZERO
	knight.hp = 100.0
	dragon_boss.next_signature = game.elapsed
	game.boss_rules.step(game,dragon_boss)
	game.elapsed += 1.0
	game.boss_rules.step(game,dragon_boss)
	check(is_equal_approx(float(knight.hp),87.0) and game.boss_rules.burns.size() == 1,"Boss cone and burn")
	game.elapsed += 1.0
	game.boss_rules.tick(game,1.0)
	check(is_equal_approx(float(knight.hp),86.0),"Boss burn tick")
	game.enemies.clear()
	game.boss_rules.reset()
	game.stage = 6
	var pulse_boss = game._spawn(true)
	pulse_boss.p = Vector2.ZERO
	pulse_boss.next_signature = game.elapsed
	game.tower_hp = 100.0
	knight.hp = 100.0
	game.boss_rules.step(game,pulse_boss)
	game.elapsed += 1.0
	game.boss_rules.tick(game,1.0)
	game.elapsed += 1.0
	game.boss_rules.tick(game,1.0)
	check(is_equal_approx(float(knight.hp),97.0) and is_equal_approx(float(game.tower_hp),98.0),"Expanding pulse hits hero and tower once")
	game.enemies.clear()
	game.boss_rules.reset()
	game.stage = 7
	var drain_boss = game._spawn(true)
	drain_boss.hp = float(drain_boss.max_hp)-10.0
	var old_boss_hp = float(drain_boss.hp)
	drain_boss.next_signature = game.elapsed
	knight.hp = 100.0
	game.boss_rules.step(game,drain_boss)
	game.elapsed += 1.0
	game.boss_rules.tick(game,1.0)
	check(is_equal_approx(float(knight.hp),98.0) and is_equal_approx(float(drain_boss.hp),old_boss_hp+1.0),"Boss life drain")
	game.enemies.clear()
	game.boss_rules.reset()
	game.stage = 8
	var lich = game._spawn(true)
	lich.next_signature = game.elapsed
	game.boss_rules.step(game,lich)
	check(game.enemies.filter(func(e): return e.kind == "lich-skeleton").size() == 4,"Lich summons four skeletons")
	game.boss_rules.die(game,lich)
	check(game.enemies.filter(func(e): return e.kind == "lich-skeleton" and e.hp <= 0).size() == 4,"Lich summons expire with owner")
	game.enemies.clear()
	game.boss_rules.reset()
	game.stage = 9
	var cult_boss = game._spawn(true)
	var ally = game._new_actor(game.heroes_by_id.archer,knight.p+Vector2(1,0))
	game.heroes.append(ally)
	knight.hp = 100.0
	ally.hp = 100.0
	cult_boss.next_signature = game.elapsed
	game.boss_rules.step(game,cult_boss)
	game._hit_hero(knight,10.0)
	check(is_equal_approx(float(ally.hp),97.0),"Covenant shares damage without recursion")
	game.enemies.clear()
	game.boss_rules.reset()
	game.stage = 10
	var final_boss = game._spawn(true)
	final_boss.next_signature = game.elapsed
	knight.hp = 100.0
	knight.p = final_boss.p
	ally.p = final_boss.p+Vector2(10,0)
	game.boss_rules.step(game,final_boss)
	game.elapsed += 1.0
	game.boss_rules.step(game,final_boss)
	check(is_equal_approx(float(knight.hp),92.0),"Final boss phase one area attack")
	game.enemies.clear()
	game.stage = 1
	var far_enemy = game._spawn(false)
	far_enemy.p = Vector2(3,0)
	knight.p = Vector2.ZERO
	knight.target_uid = -1
	check(game._hero_target(knight).uid == far_enemy.uid,"Hero acquires target")
	var near_enemy = game._spawn(false)
	near_enemy.p = Vector2(1,0)
	check(game._hero_target(knight).uid == far_enemy.uid,"Hero retains living target")
	far_enemy.hp = 0.0
	check(game._hero_target(knight).uid == near_enemy.uid,"Hero retargets on death")
	game._abandon()
	game._start_or_continue()
	game._test_stage_changed(9)
	game.test_prestige = 5
	check(game.stage == 10 and is_equal_approx(game._signature_scale(),pow(1.08,5)),"Developer stage and prestige")
	game._toggle_test(false)
	check(game.stage == 1 and game.prestige == 0,"Test stage and prestige do not leak to campaign")
	# Capture and manual magic use independent test entitlements.
	game._toggle_test(true)
	game.test_prestige = 0
	game._toggle_test_magic(true)
	game.hero_picker.select(0)
	game._queue_test()
	game._start_or_continue()
	knight = game.heroes[0]
	knight.p = Vector2(3,0)
	var captor = game._spawn(false)
	captor.p = knight.p+Vector2(0.5,0)
	game._hit_hero(knight,1000.0,false,captor)
	check(knight.capture.required == 10 and captor.capturing == knight.capture.id,"First capture and captor lock")
	game.paused = true
	check(not game.actions.press(game,knight),"Paused capture input blocked")
	game.paused = false
	for i in range(9):
		game.actions.pointer(game,knight.p)
	check(knight.hp == 0 and knight.capture.progress == 9,"Nine taps insufficient")
	game.actions.pointer(game,knight.p)
	check(knight.hp == 1 and knight.rescues == 1 and captor.capturing == 0,"Tenth tap rescues at one HP")
	game._hit_hero(knight,1000.0,false,captor)
	check(knight.hp == 1,"Rescue invulnerability")
	game.elapsed += 1.01
	game._hit_hero(knight,1000.0,false,captor)
	check(knight.capture.required == 20,"Second capture doubles threshold")
	game.actions.press(game,knight)
	game.elapsed += 1.5
	game.actions.capture_tick(game)
	check(is_equal_approx(float(knight.capture.progress),0.5),"Capture progress decays")
	captor.hp = 0.0
	game.actions.capture_tick(game)
	check(knight.hp == 1 and knight.rescues == 2,"Captor death releases hero")
	game.elapsed += 1.01
	game._hit_hero(knight,1000.0)
	check(knight.capture.required == 0,"No third rescue")
	game.elapsed += 5.0
	game.actions.capture_tick(game)
	check(knight.capture.is_empty() and knight.hp == 0 and "knight" in game.actions.removed_classes,"Failed capture removes hero for attempt")
	game._abandon()
	game._start_or_continue()
	game.hero_picker.select(0)
	game._queue_test()
	game._spell_pressed("lightning")
	game._spell_pressed("healing")
	check(game.actions.loadout(game).size() == 2,"Dual spell loadout")
	game._start_or_continue()
	knight = game.heroes[0]
	knight.p = Vector2(3,0)
	knight.hp = float(knight.base.hp)-10.0
	var dummy = game._spawn(false)
	dummy.p = knight.p
	dummy.hp = 100.0
	dummy.max_hp = 100.0
	check(game.actions.arm(game,"lightning") and game.actions.cast(game,dummy.p),"Manual lightning cast")
	check(is_equal_approx(float(dummy.hp),79.0) and not game.actions.ready(game,"lightning"),"Upgraded lightning and cooldown")
	check(game.actions.arm(game,"healing") and game.actions.cast(game,knight.p),"Independent healing cooldown")
	var health_before = float(knight.hp)
	game.elapsed += 1.0
	game.actions.tick(game,1.0)
	check(is_equal_approx(float(knight.hp),health_before+3.5),"Upgraded healing per second")
	game.actions.apply(game,"healing",knight.p,game.actions.values(game,"healing"),0.5)
	health_before = float(knight.hp)
	game.elapsed += 1.0
	game.actions.tick(game,1.0)
	check(is_equal_approx(float(knight.hp),health_before+3.5),"Overlapping healing does not stack")
	game.actions.apply(game,"frost",dummy.p,game.actions.values(game,"frost"),1.0)
	check(is_equal_approx(game._slow_at(dummy.p),0.65),"Frost slow and trap integration")
	game.actions.apply(game,"ember",dummy.p,game.actions.values(game,"ember"),1.0)
	var before_ember = float(dummy.hp)
	game.elapsed += 1.0
	game.actions.tick(game,1.0)
	check(is_equal_approx(float(dummy.hp),before_ember-2.625),"Upgraded ember damage")
	game.elapsed = 100.0
	game.actions.arm(game,"lightning")
	game.actions.cast(game,dummy.p)
	check(game.actions.echoes.size() == 1,"Third spell casts echo")
	var before_echo = float(dummy.hp)
	game.elapsed += 0.5
	game.actions.tick(game,0.5)
	check(is_equal_approx(float(dummy.hp),before_echo-10.5),"Echo at half potency")
	check(is_equal_approx(game._tower_max(),225.0),"Tower health upgrades additive")
	game.shots.clear()
	game.tower_cycles = 4
	game._fire_tower()
	check(game.shots.size() == 2 and is_equal_approx(float(game.shots[0].damage),12.0) and is_equal_approx(float(game.shots[1].damage),7.2),"Twin and fifth-cycle overload")
	check(game.shots[0].remaining == 2 and is_equal_approx(float(game.shots[0].splash),0.4),"Pierce and splash properties")
	game._abandon()
	game._start_or_continue()
	game._toggle_test(false)
	check(not game._owns("O-SP01") and not game._owns("O-TW10"),"Developer magic never grants campaign entitlements")
	# Merchant rules: isolate stock generation from campaign progression.
	var shop = game.merchant_rules
	var flags: Array = []
	for i in range(1,21):
		flags.append("R-M%02d"%i)
	shop.roll([0,1,2,3,4],10,flags,40,"mage")
	check(shop.stock.offers.size() == 10 and shop.stock.offers[0].pack == 0 and shop.stock.offers[1].pack == 4,"Recruit and newest anchors")
	check(shop.stock.offers[2].hero == "mage" and shop.stock.offers[2].anchor == "commission","Personal commission")
	check(shop.individual_price("knight") == 1 and shop.individual_price("mage") == 4 and shop.individual_price("priest") == 5,"Rarity pricing")
	check(shop.offer("box",4).list_price == 14 and shop.offer("golden",4).list_price == 15,"Booster and golden prices")
	var ordinary = shop.offer("standard",0)
	check(shop.price(ordinary) == 1,"First pack discount")
	ordinary.discount = 1
	check(shop.price(ordinary) == 1,"Discounts never stack")
	var held = 9
	check(shop.reserve(held),"Reserve nonanchor")
	var held_offer = shop.stock.offers[held].duplicate(true)
	var first_cost = shop.price(shop.stock.offers[0])
	check(shop.buy(0,40) == 40-first_cost and shop.buy(0,40) == -1,"Finite stock cannot be repurchased")
	check(shop.reroll(30) == 30 and shop.stock.free == 1,"First free reroll")
	check(shop.stock.offers[0].sold and shop.stock.offers[held] == held_offer,"Sold and reserved stock survive reroll")
	check(shop.reroll(30) == 30 and shop.stock.free == 0,"Second free reroll")
	check(shop.reroll(30) == 29 and shop.stock.paid == 1,"Paid reroll")
	var ledger = [7,0,0,0,0]
	check(shop.draw(0,ledger) == "mage" and ledger[0] == 0,"Eighth draw guarantees rarest")
	shop.roll([0,1],1,flags,5)
	check(shop.stock.offers[0].pack == 1,"Single slot newest affordable pack")
	check(shop.reroll(5) == 5 and shop.stock.offers[0].pack == 0,"Single slot can reroll to alternative")
	shop.roll([0,1,2,3,4],7,flags,100)
	shop.stock.offers = []
	for kind in ["standard","individual","double","triple","box","golden","mixed"]:
		var o = shop.offer(kind,0,"knight")
		shop.stock.offers.append(o)
		check(shop.buy(shop.stock.offers.size()-1,100) >= 0,"Can buy "+kind)
	var opened = shop.resolve([7,0,0,0,0])
	check(opened.heroes.size() == 15,"All seven products resolve correct quantity")
	check(opened.heroes[0] == "mage","Purchased pack uses pity")
	check(opened.heroes.slice(10,13) == ["knight","archer","mage"],"Golden pack full distinct roster")
	check(opened.opens.reduce(func(a,b): return a+b,0) == 7,"Pack opening ledger excludes contracts")
	game._toggle_test(true)
	game._toggle_merchant_test(true)
	var campaign_pity = game.pity_ledger.duplicate()
	var campaign_opens = game.pack_opens.duplicate()
	check(game.coins == 30 and game.slots_left == 6,"Developer merchant stock")
	game._black_preview_pressed()
	check(game.black_market.active and game.black_market.offers.size() == 3 and not "Duo Pack" in game.black_market.offers,"Black Market preview and duo eligibility")
	game._buy_offer(0)
	check(game.queue.is_empty() and game.coins == 30,"Preview cannot charge coins")
	game._black_preview_pressed()
	check(not game.black_market.active and game.black_market.returned,"One-way return to normal merchant")
	game._black_preview_pressed()
	check(not game.black_market.active,"Black Market cannot reopen during preparation")
	game._buy_offer(0)
	game._start_or_continue()
	check(game.heroes.size() == 1 and game.pity_ledger == campaign_pity and game.pack_opens == campaign_opens,"Merchant test cannot change persistent draw ledger")
	game._abandon()
	game._start_or_continue()
	game._toggle_test(false)
	check(not game.test_merchant and game.merchant_rules.stock.tiers == [0],"Developer stock never leaks to campaign")
	# Campaign progression and effect purchase fixtures.
	game.renown = 10000
	var prior_owned = game.owned.duplicate()
	check(game.progression.check(game,"O-1-K-A1").begins_with("Requires"),"Class gate blocks early hero node")
	game.class_kills["knight"] = 5
	check(game.progression.has(game,"T1-K-GATE") and game._coin_cap() == 4,"Quest completion adds two coins")
	var old_renown = game.renown
	game._purchase("O-1-K-A1")
	check(game.renown == old_renown-10 and "O-1-K-A1" in game.owned,"Hero node spends exact Renown")
	var upgraded = game.progression.base(game,game.heroes_by_id.knight)
	check(is_equal_approx(float(upgraded.hp),float(game.heroes_by_id.knight.hp)*1.5),"Hero health applied additively")
	game._purchase("O-1-K-A1")
	check(game.renown == old_renown-10,"Duplicate node purchase rejected")
	check(game.progression.check(game,"O-5-DR-A3").begins_with("Requires"),"Locked Mythic upgrade cannot charge Renown")
	check(not game.progression.can_gateway(game,1),"Stage clear required for next pack")
	game.run_highest = 1
	game._open_gateway(1)
	check(game.gateways == [2] and game.merchant_rules.stock.tiers == [0,1],"Outlaw pack unlocks in campaign")
	check(game.renown == old_renown-50,"Gateway spends forty Renown")
	game._purchase("O-2-G1")
	check(is_equal_approx(float(game.progression.base(game,game.heroes_by_id.knight).speed),float(game.heroes_by_id.knight.speed)*1.25),"General attack rate upgrade")
	game.run_highest = 3
	game._open_gateway(2)
	check(game.progression.check(game,"O-SP01").begins_with("Requires"),"Spell locked by prestige")
	game.prestige = 2
	game._purchase("O-SP01")
	check(game.actions.known(game,"lightning"),"Campaign spell purchase grants entitlement")
	game._purchase("O-SP05")
	check(is_equal_approx(float(game.actions.values(game,"lightning").amount),18.0),"Spell upgrade increases damage")
	game.shards = 10
	game._purchase("R-M01")
	game._purchase("R-M10")
	check(game.shards == 7 and game.merchant_rules.allowed("individual"),"Legacy merchant entitlement and shard debit")
	game._purchase("R-G01")
	upgraded = game.progression.base(game,game.heroes_by_id.knight)
	check(is_equal_approx(float(upgraded.hp),float(game.heroes_by_id.knight.hp)*1.75),"Ordinary and Legacy health stack additively")
	game._show_tree()
	check(is_instance_valid(game.tree_list) and game.tree_list.get_child_count() > 300,"Interactive tree includes catalogue")
	game.tree_search.text = "Knight"
	game._refresh_tree()
	check(game.tree_list.get_child_count() < 100,"Skill tree filter")
	game.tree_panel.hide()
	game._buy_offer(0)
	old_renown = game.renown
	game._purchase("O-1-G2")
	check(game.renown == old_renown and not "O-1-G2" in game.owned,"Progression edits blocked after shop purchase")
	# Early-pack upgrade fixtures use isolated ownership, no campaign purchase shortcuts.
	game._prepare()
	game._toggle_test(true)
	game.owned.clear()
	game.legacy_owned.clear()
	game.test_spell_nodes.clear()
	game.test_prestige = 0
	game.stage = 1
	game._test_stage_changed(0)
	for i in range(6):
		game.hero_picker.select(i)
		game._queue_test()
	game._start_or_continue()
	knight = game.heroes[0]
	var archer: Dictionary = game.heroes[1]
	var mage: Dictionary = game.heroes[2]
	hunter = game.heroes[3]
	barbarian = game.heroes[4]
	rogue = game.heroes[5]
	for h in game.heroes:
		h.p = Vector2.ZERO
	game.enemies.clear()
	enemy = game._spawn(false)
	enemy.p = Vector2(1,0)
	enemy.hp = 1000.0
	enemy.max_hp = 1000.0
	second = game._spawn(false)
	second.p = Vector2(1,0.2)
	second.hp = 1000.0
	second.max_hp = 1000.0
	game.test_spell_nodes = ["R-KNI-B"]
	knight.hp = 100.0
	for i in range(5):
		game._hit_hero(knight,2.0)
	check(is_equal_approx(float(knight.hp),91.0),"Knight every fifth incoming hit reduced")
	game.test_spell_nodes = ["O-1-K-A2","O-1-K-A3","O-1-K-A4","O-1-K-A5","V2-KNI-01"]
	game.rng.seed = 1234
	knight.hp = 100.0
	var old_enemy_hp = float(enemy.hp)
	for i in range(40):
		game._hit_hero(knight,0.1,false,enemy)
	check(enemy.hp < old_enemy_hp and knight.charge > 0,"Knight block retaliates and charges")
	game.test_spell_nodes = ["R-ARC-B","R-ARC-D","V2-ARC-02"]
	archer.basic_count = 3
	old_enemy_hp = float(enemy.hp)
	game._basic_attack(archer,enemy)
	check(is_equal_approx(float(enemy.hp),old_enemy_hp-float(archer.base.damage)*1.5),"Archer fourth arrow bonus")
	old_enemy_hp = float(enemy.hp)
	game._basic_attack(archer,enemy)
	check(is_equal_approx(float(enemy.hp),old_enemy_hp-float(archer.base.damage)*1.75) and game.early_upgrades.own(enemy,archer,"arrow_bleed").size() == 1,"Archer fifth arrow and bleed")
	game.test_spell_nodes = ["O-1-MG-A2","O-1-MG-A4","O-1-MG-A5"]
	game._basic_attack(mage,enemy)
	check(game.early_upgrades.burning(enemy),"Mage ignition")
	old_enemy_hp = float(enemy.hp)
	game._basic_attack(mage,enemy)
	check(is_equal_approx(float(enemy.hp),old_enemy_hp-float(mage.base.damage)*1.5),"Mage combustion")
	enemy.hp = 0.0
	old_enemy_hp = float(second.hp)
	game._on_enemy_death(enemy)
	check(is_equal_approx(float(second.hp),old_enemy_hp-float(mage.base.damage)*0.5),"Mage death burst")
	game.enemies.erase(enemy)
	game.test_spell_nodes = ["O-2-H-A2","O-2-H-A3","O-2-H-A4"]
	for i in range(4):
		game._bleed(second,hunter)
	check(second.bleeds.size() == 3,"Hunter three-stack cap")
	old_enemy_hp = float(second.hp)
	game._step_effects(0.5)
	check(float(second.hp) < old_enemy_hp-float(hunter.base.damage)*0.25/6.0*3.0,"Hunter enhanced stacked ticks")
	game.test_spell_nodes = ["O-2-B-A3","O-2-B-A4","O-2-B-B3","O-2-B-B4","O-2-B-B5"]
	barbarian.basic_count = 2
	barbarian.hp = float(barbarian.base.hp)-10.0
	barbarian.frenzy_until = game.elapsed+5.0
	var old_health = float(barbarian.hp)
	old_enemy_hp = float(second.hp)
	game._basic_attack(barbarian,second)
	check(is_equal_approx(float(second.hp),old_enemy_hp-float(barbarian.base.damage)*2.0),"Barbarian third cleave double damage")
	check(float(barbarian.hp) > old_health,"Barbarian damage lifesteal")
	old_health = float(barbarian.hp)
	game._hit_hero(barbarian,4.0)
	check(is_equal_approx(float(barbarian.hp),old_health-3.0),"Frenzy incoming reduction")
	game.test_spell_nodes = ["O-2-R-A2","O-2-R-A4","O-2-R-A5","O-2-R-B5"]
	rogue.invisible_until = game.elapsed+5.0
	for i in range(3):
		game._basic_attack(rogue,second)
	check(game.early_upgrades.own(second,rogue,"poison").size() == 6,"Smoke applies two poison stacks, six cap")
	old_enemy_hp = float(second.hp)
	game._basic_attack(rogue,second)
	check(game.early_upgrades.own(second,rogue,"poison").size() == 2 and float(second.hp) < old_enemy_hp-float(rogue.base.damage)*3.0,"Poison overload consumes six stacks")
	for node in game.progression.nodes:
		if node.begins_with("O-1-K-") or node.begins_with("O-2-R-"):
			check(game.progression.supported(node),"Early branch enabled "+node)
	# Devotion / Occult upgrade fixtures, with deterministic direct combat events.
	game._prepare()
	game.test_spell_nodes.clear()
	for i in range(6,12):
		game.hero_picker.select(i)
		game._queue_test()
	game._start_or_continue()
	paladin = game.heroes[0]
	nun = game.heroes[1]
	priest = game.heroes[2]
	shaman = game.heroes[3]
	druid = game.heroes[4]
	warlock = game.heroes[5]
	for h in game.heroes:
		h.p = Vector2.ZERO
	game.enemies.clear()
	enemy = game._spawn(false)
	enemy.p = Vector2(1,0)
	enemy.hp = 1000.0
	enemy.max_hp = 1000.0
	second = game._spawn(false)
	second.p = Vector2(1,0.2)
	second.hp = 1000.0
	second.max_hp = 1000.0
	game.test_spell_nodes = ["O-3-P-B2","O-3-P-B5","R-PAL-D","O-3-P-A5","V2-PAL-01"]
	game._hero_special(paladin,20.0)
	check(is_equal_approx(float(nun.shield),float(nun.base.hp)*0.27),"Aegis absorption upgrade")
	var prior_charge = float(paladin.charge)
	game._hit_hero(nun,float(nun.shield))
	check(nun.aegis_guard_until > game.elapsed and paladin.charge > prior_charge,"Aegis break grants guard and owner charge")
	paladin.basic_count = 2
	game._basic_attack(paladin,enemy)
	check(is_equal_approx(float(game.hazards.back().left),4.0) and is_equal_approx(float(game.hazards.back().dps),float(paladin.base.damage)*0.3),"Empowered extended hammer patch")
	game.hazards.clear()
	game.test_spell_nodes = ["O-3-N-A3","O-3-N-A4","O-3-N-A5","O-3-N-B4","O-3-N-B5","V2-NUN-02"]
	nun.combo = 2
	nun.hp = float(nun.base.hp)*0.5
	old_enemy_hp = float(enemy.hp)
	game._basic_attack(nun,enemy)
	check(is_equal_approx(float(enemy.hp),old_enemy_hp-float(nun.base.damage)*2.0) and nun.combo_boost == 1.25,"Nun enhanced third hit and next combo")
	priest.hp = float(priest.base.hp)*0.2
	game._hero_special(nun,20.0)
	var heal_before = float(priest.hp)
	game.elapsed += 0.5
	game._step_effects(0.5)
	check(is_equal_approx(float(priest.hp),heal_before+1.5),"Sanctuary doubles low-health healing")
	game.elapsed = float(nun.sanctuary_until)
	game._step_effects(0.1)
	check(float(priest.shield) >= float(priest.base.hp)*0.15,"Sanctuary expiry shield")
	game.test_spell_nodes = ["O-3-PR-A3","O-3-PR-A4","O-3-PR-B4","V2-PRI-02"]
	priest.casts = 2
	game._hero_special(priest,20.0)
	check(is_equal_approx(float(nun.blessing_until)-game.elapsed,float(game.balance.abilities.priest.blessingDurationSeconds)*2.0),"Third blessing lasts twice as long")
	game._basic_attack(priest,enemy)
	game.elapsed += 1.0
	game._step_effects(1.0)
	check(enemy.priest_brand_until > game.elapsed,"Priest marks enemy")
	old_enemy_hp = float(enemy.hp)
	game._damage(enemy,10.0,"nun",nun.uid)
	check(is_equal_approx(float(enemy.hp),old_enemy_hp-11.5),"Marked enemy amplifies other hero damage")
	game.test_spell_nodes = ["O-4-S-A2","O-4-S-B3","O-4-S-B5","V2-SHA-02"]
	game._hero_special(shaman,20.0)
	var totem: Dictionary = game.totems[0]
	for i in range(5):
		game.mid_upgrades.hit_totem(game,totem,0.1)
	check(shaman.charge > 0,"Totem hit charge")
	game.mid_upgrades.hit_totem(game,totem,1000.0)
	check(totem.reformed and is_equal_approx(float(totem.hp),float(totem.max_hp)*0.3) and shaman.totem_vengeance,"Totem reforms once and primes vengeance")
	game.mid_upgrades.hit_totem(game,totem,1000.0)
	check(totem.hp <= 0,"Totem cannot reform twice")
	game._basic_attack(shaman,enemy)
	check(not shaman.totem_vengeance and game.early_upgrades.own(enemy,shaman,"corrosion").size() == 1,"Vial consumes vengeance and applies corrosion")
	game.test_spell_nodes = ["O-4-D-A2","O-4-D-B4","O-4-D-B5","V2-DRU-01","V2-DRU-02","R-DRU-D"]
	druid.casts = 2
	game._hero_special(druid,20.0)
	check(is_equal_approx(float(druid.bear_until)-game.elapsed,float(game.balance.abilities.druid.bearFormDurationSeconds)*2.0) and is_equal_approx(float(druid.shield),float(druid.base.hp)*0.25),"Bear duration and shield")
	druid.hp = float(druid.base.hp)*0.5
	druid.claws = 2
	heal_before = float(druid.hp)
	game._basic_attack(druid,enemy)
	check(druid.hp > heal_before and game.early_upgrades.own(enemy,druid,"thorns").size() == 1,"Third claw triggers vine and lifesteal")
	game.elapsed = float(druid.bear_until)
	heal_before = float(druid.hp)
	game.mid_upgrades.tick(game)
	check(is_equal_approx(float(druid.hp),heal_before+float(druid.base.hp)*0.1),"Bear exit healing")
	game.test_spell_nodes = ["O-4-W-A2","O-4-W-A3","O-4-W-A4","O-4-W-A5","O-4-W-B4","O-4-W-B5","V2-WAR-01","V2-WAR-02"]
	game._basic_attack(warlock,enemy)
	var mark: Dictionary = enemy.doom_marks.back()
	check(is_equal_approx(float(mark.until)-game.elapsed,7.5),"Doom duration")
	enemy.hp = 1.0
	game.mid_upgrades.siphon(game,warlock,enemy,game.balance.abilities.warlock)
	old_enemy_hp = float(second.hp)
	game.mid_upgrades.death(game,enemy)
	check(float(second.hp) < old_enemy_hp and is_equal_approx(float(warlock.doom_bonus),0.05) and game.hazards.back().no_doom,"Siphon kill triggers doom bonus and dark flames")
	for node in game.progression.nodes:
		if node.begins_with("O-3-P-") or node.begins_with("O-4-W-"):
			check(game.progression.supported(node),"Mid branch enabled "+node)
	# Consolidated gameplay milestone: all audit nodes registered and campaign state transitions.
	game._prepare()
	game.test_spell_nodes.clear()
	for i in range(12,15):
		game.hero_picker.select(i)
		game._queue_test()
	game._start_or_continue()
	beast = game.heroes[0]
	necro = game.heroes[1]
	dragon = game.heroes[2]
	for h in game.heroes:
		h.p = Vector2.ZERO
	game.enemies.clear()
	enemy = game._spawn(false)
	enemy.p = Vector2(1,0)
	enemy.hp = 10000.0
	enemy.max_hp = 10000.0
	game.test_spell_nodes = ["O-5-BM-B4","O-5-BM-A3","O-5-BM-A4","O-5-BM-A5"]
	var hound: Dictionary = {}
	for i in range(3):
		hound = game._spawn_summon(beast,"hound",Vector2.ZERO,4)
	check(hound.base.name == "Alpha Hound" and hound.base.hp > game.balance.summons.hound.hp,"Third hound is Alpha")
	beast.basic_count = 2
	game._basic_attack(beast,enemy)
	check(hound.whip_boost,"Whip primes owned hounds")
	beast.hp = float(beast.base.hp)*0.5
	var owner_hp = float(beast.hp)
	game._basic_attack(hound,enemy)
	check(beast.hp > owner_hp and not hound.whip_boost,"Hound lifesteal and one-use boost")
	game.test_spell_nodes = ["O-5-NE-B4","V2-NEC-02"]
	var raised: Dictionary = {}
	for i in range(5):
		raised = game._spawn_summon(necro,"undead",Vector2.ZERO,9)
	check(raised.base.name == "Death Knight","Fifth undead is Death Knight")
	game._hit_hero(raised,1000.0,false,enemy)
	check(is_equal_approx(float(necro.grave_vengeance),0.05),"Undead destruction adds beam bonus")
	game.test_spell_nodes = ["O-5-DR-A3","O-5-DR-A5","O-5-DR-B2","O-5-DR-B5","V2-DRA-02"]
	dragon.hp = float(dragon.base.hp)*0.3
	game._hit_hero(dragon,float(dragon.base.hp)*0.1,false,enemy)
	check(dragon.dragonheart and dragon.hp > float(dragon.base.hp)*0.25,"Dragonheart activates once")
	check(game.early_upgrades.burning(enemy),"Dragon retaliation burn")
	dragon.casts = 2
	game._hero_special(dragon,20.0)
	check(dragon.breath_lunges == 3 and game.early_upgrades.own(enemy,dragon,"burn").size() == 1,"Dragon breath upgrades and refresh")
	for id in game.progression.nodes:
		check(game.progression.supported(id),"Audit upgrade enabled "+id)
	check(game.campaign.wave(1).slots == 100 and game.campaign.wave(5).boss == 1 and game.campaign.wave(50).boss == 10,"Endless schedule normalization")
	check(game.campaign.invasion(2,5,false) and not game.campaign.invasion(2,5,true),"Faction eligibility respects protection")
	game._abandon()
	game._start_or_continue()
	game._toggle_test(false)
	game._prepare()
	game.owned.clear()
	game.legacy_owned = ["R-E03","R-G01"]
	game.run_highest = 5
	game.prestige = 2
	game.shards = 2.0
	game.discovered_heroes = ["knight"]
	game.owned_skins = ["knight:epic"]
	game.class_kills["knight"] = 5
	game.gateways = [2,3]
	game._prestige_now()
	check(game.prestige == 3 and game.shards == 7.0 and game.renown == 10,"Prestige payout and starting Renown")
	check(game.stage == 1 and game.gateways.is_empty() and game.class_kills.knight == 0 and game.legacy_owned.size() == 2 and "knight:epic" in game.owned_skins,"Prestige resets only run state")
	game.skin_streak = 3
	var skin = game.campaign.box(game)
	check(not skin.is_empty() and not skin.duplicate and game.shards == 6.0 and game.owned_skins.size() == 2,"Guaranteed new skin after three duplicates")
	game._buy_offer(0)
	var snapshot = game._preparation_snapshot()
	var old_balance = game.coins
	game._prepare(false)
	check(game._restore_preparation(snapshot) and game.coins == old_balance and game.queue.size() == 1,"Restore sold stock without duplicate purchase")
	game._start_or_continue()
	game.enemies.clear()
	var mutation = game._spawn(false,"mutated")
	mutation.hp = 0.0
	var old_shards = game.shards
	game._resolve_deaths()
	check(game.shards == old_shards+1.0,"Mutated enemy awards Shard")
	var legion = game._spawn_faction(0)
	legion.hp = 0.0
	old_shards = game.shards
	game._resolve_deaths()
	check(game.shards == old_shards+1.0 and game.enemies.is_empty(),"Faction reward independent of campaign boss")
	game._abandon()
	game._start_or_continue()
	game.campaign_complete = true
	game.run_highest = 10
	game._toggle_endless()
	check(game.endless_wave == 1 and game.stage == 1 and game._wave_slots() == 100,"Enter Endless after campaign")
	game._buy_offer(0)
	game._start_or_continue()
	game._finish(true)
	check(game.endless_wave == 2 and game.endless_best == 1,"Endless clear advances wave")
	game._start_or_continue()
	check(game.stage == 2,"Endless family updates on preparation")
	game._buy_offer(0)
	game._start_or_continue()
	game._finish(false)
	check(game.endless_wave == 0 and game.campaign_complete and game.stage == 10,"Endless loss retains campaign completion")
	# Black Market products use only developer coins and temporary reward state.
	game._start_or_continue()
	game._toggle_test(true)
	game._toggle_merchant_test(true)
	var persistent_shards = game.shards
	var persistent_skins = game.owned_skins.duplicate()
	game.black_market.active = true
	game.black_market.offers = ["Golden Pack","Cursed Idol","Royal Guard"]
	game.black_pack_picker.select(0)
	game._black_buy(0)
	game._black_buy(1)
	game._black_buy(2)
	check(game.black_market.units == ["knight","archer","mage"] and game.coins == 27,"Golden Pack yields each hero; test coin debit")
	game._black_buy(0)
	check(game.coins == 27,"Black Market prevents duplicate transaction")
	game._start_or_continue()
	check(game.heroes.size() == 3 and is_equal_approx(float(game.heroes[0].base.hp),float(game.progression.base(game,game.heroes_by_id.knight).hp)*0.5),"Cursed Idol deploys half HP")
	var original_tower = game.tower_hp
	game._tower_hit(20.0)
	check(game.tower_hp == original_tower and game.black_market.tower_shield > 0,"Royal Guard absorbs tower damage")
	game.black_market.modifiers.append("Phoenix Feather")
	knight = game.heroes[0]
	game._hit_hero(knight,10000.0)
	check(knight.hp == knight.base.hp and game.black_market.phoenix_used,"Phoenix Feather restores first defeated hero")
	game._hit_hero(knight,10000.0)
	check(knight.hp == 0,"Phoenix Feather only triggers once")
	game.black_market.modifiers.append("Blood Moon")
	var ordinary_stats = game.balance.stages[game.stage-1].basic
	check(is_equal_approx(float(game._scaled(ordinary_stats).hp),float(ordinary_stats.hp)*pow(1.08,game._effective_prestige())*1.5),"Blood Moon enemy HP")
	game._abandon()
	game._start_or_continue()
	game.black_market.active = true
	game.black_market.offers = ["Mercenary Company","Royal Loot Box","Shard Pouch"]
	for i in range(3):
		game._black_buy(i)
	check(game.black_market.units.size() == 5 and game.black_market.units.all(func(id): return id == game.black_market.units[0]),"Mercenary Company yields five matching heroes")
	check(game.black_market.temporary_skins.size() == 1 and game.black_market.preview_shards >= 1 and game.black_market.preview_shards <= 3,"Temporary loot box and Shard pouch")
	check(game.shards == persistent_shards and game.owned_skins == persistent_skins,"Black Market preview never changes campaign rewards")
	game._black_preview_pressed()
	check(game.black_market.returned and game.black_market.units.size() == 5,"Returning to merchant preserves test purchases")
	game.enemies.clear()
	game.queue_free()
	if failures.is_empty():
		print("Native migration smoke checks passed")
		quit(0)
	else:
		print("Native migration smoke checks failed: ",failures)
		quit(1)
