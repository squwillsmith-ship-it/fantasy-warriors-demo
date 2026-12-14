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
	game.enemies.clear()
	game.queue_free()
	if failures.is_empty():
		print("Native migration smoke checks passed")
		quit(0)
	else:
		print("Native migration smoke checks failed: ",failures)
		quit(1)
