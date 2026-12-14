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
	game.queue_free()
	if failures.is_empty():
		print("Native migration smoke checks passed")
		quit(0)
	else:
		print("Native migration smoke checks failed: ",failures)
		quit(1)
