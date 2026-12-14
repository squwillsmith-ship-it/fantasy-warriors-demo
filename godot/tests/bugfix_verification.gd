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
	g.world.verification_mode = not persist
	g.world.save_path = PATH
	root.add_child(g)
	g.set_physics_process(false)
	return g
func _run():
	cleanup()
	var g = game(true)
	check(FileAccess.file_exists(PATH) and not g.world.save_failed,"Fresh campaign saved to fixture path")
	g.world.renown = 1000
	g.world.owned = ["D-T1-1","D-T1-2","D-T1-3","D-T1-4","D-T2-1"]
	g.world.legacy_owned = ["R-M01","R-M02","R-M06","R-E01"]
	g.world.gateways = [2]
	g.world._prepare()
	var iterations = 0
	while g.world.merchant_rules.stock.free>0 and iterations<10:
		check(g.world.merchant_rules.can_reroll(g.world.coins),"Free reroll available")
		g.world._reroll_shop()
		iterations += 1
	check(g.world.merchant_rules.stock.free==0,"Free allowance spent")
	check(g.world.merchant_rules.can_reroll(g.world.coins),"Paid reroll available")
	g.world._reroll_shop()
	var coins = g.world.coins
	var stock = g.world.merchant_rules.stock.offers.duplicate(true)
	var paid = g.world.merchant_rules.stock.paid
	var rerolls = g.world.merchant_rules.stock.rerolls
	g.world._purchase("O-TW01")
	check(g.world.coins==coins and g.world.merchant_rules.stock.offers==stock,"Combat upgrade preserves stock and spent coins")
	check(g.world.merchant_rules.stock.free==0 and g.world.merchant_rules.stock.paid==paid,"Combat upgrade preserves used allowances")
	g.world._purchase("D-T2-2")
	check(g.world.coins==coins and g.world.merchant_rules.stock.free==0 and g.world.merchant_rules.stock.paid==paid and g.world.merchant_rules.stock.rerolls==rerolls,"Merchant unlock preserves reroll spending")
	g.world._buy_offer(0)
	var snapshot = g.world._preparation_snapshot()
	var saved_renown = g.world.renown
	g._toggle_test(true)
	g.world.test_spell_nodes = ["O-SP01"]
	g._toggle_test(false)
	check(g.world.coins==snapshot.coins and g.world.queue.size()==1 and g.world.test_spell_nodes.is_empty(),"Sandbox restores purchased stock and clears test upgrades")
	var invalid = snapshot.duplicate(true)
	invalid.stock.offers[0].erase("qty")
	check(not g.world._restore_preparation(invalid),"Incomplete offer rejected")
	g.world._save_progress()
	g.queue_free()
	await process_frame
	g = game(true)
	check(g.world.renown==saved_renown and g.world.coins==snapshot.coins and g.world.queue.size()==1,"Actual disk reload restores paid purchase and currency")
	check(g.world.merchant_rules.stock.offers[0].sold and g.world.merchant_rules.stock.paid==paid,"Actual disk reload restores sold status and paid allowance")
	g.world._buy_offer(0)
	check(g.world.queue.size()==1,"Reload cannot repurchase sold offer")
	g.world._start_or_continue()
	check(g.world.mode=="battle" and g.world.heroes.size()==1,"Restored purchase deploys once")
	if g.native_ui.reveal_active:
		g.native_ui.close_reveal()
	g.world._finish(true)
	check(int(g.world.save_io.read(PATH).stage)==2 and int(g.world.save_io.read(PATH).run_highest)==1,"Victory commits stage and clear together")
	g.world._start_or_continue()
	check(g.world.stage==2 and int(g.world.save_io.read(PATH).stage)==2,"Continue does not skip a stage")
	g.world._save_progress()
	var backup = g.world.save_io.decode(PATH+".bak")
	check(backup!=null and int(backup.stage)==2,"Last valid save backed up")
	var corrupt = FileAccess.open(PATH,FileAccess.WRITE)
	corrupt.store_string("{ interrupted")
	corrupt.close()
	check(g.world.save_io.read(PATH)!=null and int(g.world.save_io.read(PATH).stage)==2,"Interrupted JSON recovers backup")
	g.queue_free()
	await process_frame
	g = game(true)
	check(g.world.stage==2 and not g.world.save_failed,"Recovery restores valid primary save")
	g.world.verification_mode = true
	g._toggle_test(true)
	g.world.test_spell_nodes = g.world.progression.nodes.keys()
	g.hero_picker.select(2)
	g._queue_test()
	g.hero_picker.select(13)
	g._queue_test()
	g.world._start_or_continue()
	var mage = g.world.heroes[0]
	var copy = g.world._new_actor(mage.base.duplicate(true),Vector2.ZERO)
	copy.summon = "spectral"
	copy.base.damage = 10.0
	copy.expires = INF
	g.world.heroes.append(copy)
	var target = g.world._spawn(false)
	target.p = Vector2(1,0)
	target.hp = 5.0
	target.max_hp = 5.0
	var nearby = g.world._spawn(false)
	nearby.p = Vector2(1.1,0)
	nearby.hp = 100.0
	nearby.max_hp = 100.0
	g.world._basic_attack(copy,target)
	check(target.hp<=0 and nearby.hp==100.0 and target.last_kind=="spectral" and target.last_hero=="","Spectral basic does not apply class effects or credit")
	var count = g.world.heroes.size()
	g.world._resolve_deaths()
	check(g.world.heroes.size()==count,"Spectral kill does not recursively raise undead")
	var h = g.world.heroes[0]
	h.hp = 0.0
	check(g.world.actions.down(g.world,h,nearby),"Capture initialized")
	check(int(h.capture.required)==5,"Field Medic reduces first rescue only")
	for i in range(5):
		g.world.actions.press(g.world,h)
	check(h.hp==1.0 and h.capture.is_empty() and h.rescues==1,"Rescue threshold and one HP")
	g.world._hit_hero(h,999.0)
	check(h.hp==1.0,"Rescue invulnerability")
	g.world.elapsed+=1.1
	g.world._hit_hero(h,999.0,false,nearby)
	check(not h.capture.is_empty() and int(h.capture.required)==20,"Second rescue threshold")
	# Verify Soul Harvest goes to the actual beam killer, even when another necromancer is next in the rotation.
	g.world.heroes.clear()
	g.world.enemies.clear()
	var base: Dictionary = g.world.progression.base(g.world,g.world.heroes_by_id.necromancer)
	var necro_a = g.world._new_actor(base.duplicate(true),Vector2.ZERO)
	var necro_b = g.world._new_actor(base.duplicate(true),Vector2(1,0))
	g.world.heroes.append_array([necro_a,necro_b])
	g.world.necro_round_robin = 0
	var victim = g.world._spawn(false)
	victim.hp = 0.0
	victim.last_owner = necro_b.uid
	victim.last_kind = "beam"
	g.world._on_enemy_death(victim)
	check(g.world.heroes.filter(func(unit): return unit.summon=="undead" and unit.owner==necro_b.uid).size()==2,"Soul Harvest credited to beam killer")
	check(g.world.heroes.filter(func(unit): return unit.summon=="undead" and unit.owner==necro_a.uid).is_empty(),"No misdirected Soul Harvest")
	# Reset transient control and delayed hits on boss rebirth.
	g.world.enemies.clear()
	g.world.stage = 10
	var boss = g.world._spawn(true)
	boss.hp = 0.0
	boss.stun = 5.0
	boss.priest_brand_until = g.world.elapsed+10.0
	boss.weak_until = g.world.elapsed+10.0
	g.world.pending_hits.append({"target":boss,"at":g.world.elapsed+1.0,"hero":"priest","damage":20.0,"owner":necro_a.uid})
	necro_a.beam_target = boss.uid
	necro_a.beam_time = 3.0
	g.world._resolve_deaths()
	check(boss.phase==2 and boss.hp>0 and not boss.has("stun") and not boss.has("priest_brand_until") and not boss.has("weak_until"),"Boss rebirth clears stale effects")
	check(g.world.pending_hits.is_empty() and necro_a.beam_target==-1 and necro_a.beam_time==0.0,"Boss rebirth discards prior phase hits and beam ramp")
	boss.hp = 0.0
	g.world._resolve_deaths()
	check(boss.phase==3 and boss.hp>0,"Final boss third phase")
	# Isolated merchant soft-lock checks.
	g.world._abandon()
	g.world._start_or_continue()
	g._toggle_test(false)
	g.world.merchant_rules.roll([0],3,["R-M06"],2)
	g.world.merchant_rules.stock.offers[1].anchor = ""
	g.world.merchant_rules.stock.offers[1].list_price = 2
	g.world.merchant_rules.stock.offers[2].list_price = 2
	check(not g.world.merchant_rules.can_reroll(2,true) and g.world.merchant_rules.reroll(2,true)==-1,"Paid reroll cannot strand empty deployment")
	check(g.world.merchant_rules.can_reroll(2,false),"Paid reroll allowed when unit already queued")
	g.world.coins = 3
	g.world.queue.clear()
	g.world.black_market.reset()
	g.world.black_market.active = true
	g.world.black_market.offers = ["Royal Guard","Phoenix Feather","Golden Pack"]
	check(not g.world.black_market.can_buy(g.world,0,0) and not g.world.black_market.can_buy(g.world,1,0),"Modifier purchases cannot consume final unit budget")
	g.world.coins = 5
	check(g.world.black_market.can_buy(g.world,0,0),"Modifier purchase allowed with affordable remaining unit")
	g.queue_free()
	await process_frame
	cleanup()
	if failures.is_empty():
		print("Native bugfix verification passed")
		quit(0)
	else:
		print("Native bugfix verification failures: ",failures)
		quit(1)
