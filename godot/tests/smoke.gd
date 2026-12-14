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
	var before_ray = float(enemy.hp)
	priest.hp = 0
	game.elapsed += 1.0
	game._step_effects(1.0)
	check(game.pending_hits.is_empty() and float(enemy.hp) < before_ray,"Delayed hits resolve after caster death")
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
	game.enemies.clear()
	game.queue_free()
	if failures.is_empty():
		print("Native migration smoke checks passed")
		quit(0)
	else:
		print("Native migration smoke checks failed: ",failures)
		quit(1)
