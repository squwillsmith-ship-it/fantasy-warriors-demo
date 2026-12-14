extends SceneTree
# Focused regression tests. Disk fixtures use a separate user:// file, never the player's save.
const PATH = "user://verification_bugfix.json"
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)
func cleanup():
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(PATH+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+suffix))
func game(persist: bool):
	var g = load("res://main.tscn").instantiate()
	g.verification_mode = not persist
	g.save_path = PATH
	root.add_child(g)
	g.set_physics_process(false)
	return g
func _run():
	cleanup()
	var g = game(true)
	check(FileAccess.file_exists(PATH) and not g.save_failed,"Fresh campaign saved to fixture path")
	g.renown = 1000
	g.owned = ["D-T1-1","D-T1-2","D-T1-3","D-T1-4","D-T2-1"]
	g.legacy_owned = ["R-M01","R-M02","R-M06","R-E01"]
	g.gateways = [2]
	g._prepare()
	var iterations = 0
	while g.merchant_rules.stock.free>0 and iterations<10:
		check(g.merchant_rules.can_reroll(g.coins),"Free reroll available")
		g._reroll_shop()
		iterations += 1
	check(g.merchant_rules.stock.free==0,"Free allowance spent")
	check(g.merchant_rules.can_reroll(g.coins),"Paid reroll available")
	g._reroll_shop()
	var coins = g.coins
	var stock = g.merchant_rules.stock.offers.duplicate(true)
	var paid = g.merchant_rules.stock.paid
	var rerolls = g.merchant_rules.stock.rerolls
	g._purchase("O-TW01")
	check(g.coins==coins and g.merchant_rules.stock.offers==stock,"Combat upgrade preserves stock and spent coins")
	check(g.merchant_rules.stock.free==0 and g.merchant_rules.stock.paid==paid,"Combat upgrade preserves used allowances")
	g._purchase("D-T2-2")
	check(g.coins==coins and g.merchant_rules.stock.free==0 and g.merchant_rules.stock.paid==paid and g.merchant_rules.stock.rerolls==rerolls,"Merchant unlock preserves reroll spending")
	g._buy_offer(0)
	var snapshot = g._preparation_snapshot()
	var saved_renown = g.renown
	g._toggle_test(true)
	g.test_spell_nodes = ["O-SP01"]
	g._toggle_test(false)
	check(g.coins==snapshot.coins and g.queue.size()==1 and g.test_spell_nodes.is_empty(),"Sandbox restores purchased stock and clears test upgrades")
	var invalid = snapshot.duplicate(true)
	invalid.stock.offers[0].erase("qty")
	check(not g._restore_preparation(invalid),"Incomplete offer rejected")
	g._save_progress()
	g.queue_free()
	await process_frame
	g = game(true)
	print("RESTORE_DIAGNOSTIC "+JSON.stringify({"saved_renown":saved_renown,"actual_renown":g.renown,"expected_coins":snapshot.coins,"actual_coins":g.coins,"queue":g.queue,"loaded":g.saved_preparation,"current":g._preparation_snapshot(),"expected_flags":g.owned+g.legacy_owned,"restored_again":g._restore_preparation(g.saved_preparation)}))
	check(g.renown==saved_renown and g.coins==snapshot.coins and g.queue.size()==1,"Actual disk reload restores paid purchase and currency")
	check(g.merchant_rules.stock.offers[0].sold and g.merchant_rules.stock.paid==paid,"Actual disk reload restores sold status and paid allowance")
	g._buy_offer(0)
	check(g.queue.size()==1,"Reload cannot repurchase sold offer")
	g._start_or_continue()
	check(g.mode=="battle" and g.heroes.size()==1,"Restored purchase deploys once")
	if g.native_ui.reveal_active:
		g.native_ui.close_reveal()
	g._finish(true)
	check(int(g.save_io.read(PATH).stage)==2 and int(g.save_io.read(PATH).run_highest)==1,"Victory commits stage and clear together")
	g._start_or_continue()
	check(g.stage==2 and int(g.save_io.read(PATH).stage)==2,"Continue does not skip a stage")
	g._save_progress()
	var backup = g.save_io.decode(PATH+".bak")
	check(backup!=null and int(backup.stage)==2,"Last valid save backed up")
	var corrupt = FileAccess.open(PATH,FileAccess.WRITE)
	corrupt.store_string("{ interrupted")
	corrupt.close()
	check(g.save_io.read(PATH)!=null and int(g.save_io.read(PATH).stage)==2,"Interrupted JSON recovers backup")
	g.queue_free()
	await process_frame
	g = game(true)
	check(g.stage==2 and not g.save_failed,"Recovery restores valid primary save")
	g.verification_mode = true
	g._toggle_test(true)
	g.test_spell_nodes = g.progression.nodes.keys()
	g.hero_picker.select(2)
	g._queue_test()
	g.hero_picker.select(13)
	g._queue_test()
	g._start_or_continue()
	var mage = g.heroes[0]
	var copy = g._new_actor(mage.base.duplicate(true),Vector2.ZERO)
	copy.summon = "spectral"
	copy.base.damage = 10.0
	copy.expires = INF
	g.heroes.append(copy)
	var target = g._spawn(false)
	target.p = Vector2(1,0)
	target.hp = 5.0
	target.max_hp = 5.0
	var nearby = g._spawn(false)
	nearby.p = Vector2(1.1,0)
	nearby.hp = 100.0
	nearby.max_hp = 100.0
	g._basic_attack(copy,target)
	check(target.hp<=0 and nearby.hp==100.0 and target.last_kind=="spectral" and target.last_hero=="","Spectral basic does not apply class effects or credit")
	var count = g.heroes.size()
	g._resolve_deaths()
	check(g.heroes.size()==count,"Spectral kill does not recursively raise undead")
	var h = g.heroes[0]
	h.hp = 0.0
	check(g.actions.down(g,h,nearby),"Capture initialized")
	check(int(h.capture.required)==5,"Field Medic reduces first rescue only")
	for i in range(5):
		g.actions.press(g,h)
	check(h.hp==1.0 and h.capture.is_empty() and h.rescues==1,"Rescue threshold and one HP")
	g._hit_hero(h,999.0)
	check(h.hp==1.0,"Rescue invulnerability")
	g.elapsed+=1.1
	g._hit_hero(h,999.0,false,nearby)
	check(not h.capture.is_empty() and int(h.capture.required)==20,"Second rescue threshold")
	g.queue_free()
	await process_frame
	cleanup()
	if failures.is_empty():
		print("Native bugfix verification passed")
		quit(0)
	else:
		print("Native bugfix verification failures: ",failures)
		quit(1)
