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
	# Verify Soul Harvest goes to the actual beam killer, even when another necromancer is next in the rotation.
	g.heroes.clear()
	g.enemies.clear()
	var base: Dictionary = g.progression.base(g,g.heroes_by_id.necromancer)
	var necro_a = g._new_actor(base.duplicate(true),Vector2.ZERO)
	var necro_b = g._new_actor(base.duplicate(true),Vector2(1,0))
	g.heroes.append_array([necro_a,necro_b])
	g.necro_round_robin = 0
	var victim = g._spawn(false)
	victim.hp = 0.0
	victim.last_owner = necro_b.uid
	victim.last_kind = "beam"
	g._on_enemy_death(victim)
	check(g.heroes.filter(func(unit): return unit.summon=="undead" and unit.owner==necro_b.uid).size()==2,"Soul Harvest credited to beam killer")
	check(g.heroes.filter(func(unit): return unit.summon=="undead" and unit.owner==necro_a.uid).is_empty(),"No misdirected Soul Harvest")
	# Reset transient control and delayed hits on boss rebirth.
	g.enemies.clear()
	g.stage = 10
	var boss = g._spawn(true)
	boss.hp = 0.0
	boss.stun = 5.0
	boss.priest_brand_until = g.elapsed+10.0
	boss.weak_until = g.elapsed+10.0
	g.pending_hits.append({"target":boss,"at":g.elapsed+1.0,"hero":"priest","damage":20.0,"owner":necro_a.uid})
	necro_a.beam_target = boss.uid
	necro_a.beam_time = 3.0
	g._resolve_deaths()
	check(boss.phase==2 and boss.hp>0 and not boss.has("stun") and not boss.has("priest_brand_until") and not boss.has("weak_until"),"Boss rebirth clears stale effects")
	check(g.pending_hits.is_empty() and necro_a.beam_target==-1 and necro_a.beam_time==0.0,"Boss rebirth discards prior phase hits and beam ramp")
	boss.hp = 0.0
	g._resolve_deaths()
	check(boss.phase==3 and boss.hp>0,"Final boss third phase")
	# Isolated merchant soft-lock checks.
	g._abandon()
	g._start_or_continue()
	g._toggle_test(false)
	g.merchant_rules.roll([0],3,["R-M06"],2)
	g.merchant_rules.stock.offers[1].anchor = ""
	g.merchant_rules.stock.offers[1].list_price = 2
	g.merchant_rules.stock.offers[2].list_price = 2
	check(not g.merchant_rules.can_reroll(2,true) and g.merchant_rules.reroll(2,true)==-1,"Paid reroll cannot strand empty deployment")
	check(g.merchant_rules.can_reroll(2,false),"Paid reroll allowed when unit already queued")
	g.coins = 3
	g.queue.clear()
	g.black_market.reset()
	g.black_market.active = true
	g.black_market.offers = ["Royal Guard","Phoenix Feather","Golden Pack"]
	check(not g.black_market.can_buy(g,0,0) and not g.black_market.can_buy(g,1,0),"Modifier purchases cannot consume final unit budget")
	g.coins = 5
	check(g.black_market.can_buy(g,0,0),"Modifier purchase allowed with affordable remaining unit")
	g.queue_free()
	await process_frame
	cleanup()
	if failures.is_empty():
		print("Native bugfix verification passed")
		quit(0)
	else:
		print("Native bugfix verification failures: ",failures)
		quit(1)
