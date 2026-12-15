extends SceneTree
# Exercise production lifecycle/effect paths without fixture reconciliation.
const World = preload("res://core/battle_world.gd")
const Scheduler = preload("res://combat/hit_scheduler.gd")
var failures: Array[String] = []

func _initialize():
	call_deferred("_run")

func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)

func _run():
	var g = World.new()
	g.verification_mode = true
	g.reconcile_test_arrays = false
	g.simulation_mode = true
	check(g.initialize_catalogue(),"Catalogue")
	g.initialize_session()
	g.renown = 15
	check(g.profile_state.renown==15,"Profile backing storage")
	g.campaign_state.prestige = 2
	check(g.prestige==2,"Campaign backing storage")
	g.merchant_state.coins = 7
	check(g.coins==7,"Merchant backing storage")
	g.sandbox = true
	g.queue.append("mage")
	g._start_or_continue()
	check(g.combat_state.heroes.size()==1,"Combat backing storage")
	var h = g.heroes[0]
	check(g.entity_registry.hero(h.uid)==h,"Deployment registered")
	var e = g._spawn(false,"basic")
	var other = g._spawn(false,"basic")
	check(g.entity_registry.enemy(e.uid)==e and g.entity_registry.enemy(other.uid)==other,"Enemy spawn registered")
	g._move_enemy(e,Vector2(1,0))
	check(e.p==Vector2(1,0),"Central movement")
	g.early_upgrades.status(g,e,h,"burn",2.0,2.0)
	g._bleed(other,h)
	check(g.effect_registry.status_targets.has(e.uid) and g.effect_registry.bleed_targets.has(other.uid),"Active effects registered")
	check(g.effect_registry.active_statuses()==[e] and g.effect_registry.active_bleeds()==[other],"Ordered active subsets")
	var old_snapshot: Array = g.effect_registry.active_statuses()
	g.early_upgrades.status(g,other,h,"burn",2.0,2.0)
	check(g.effect_registry.active_statuses()==[e,other] and old_snapshot==[e],"Membership invalidation preserves active snapshot")
	g._remove_enemy(e)
	check(g.entity_registry.enemy(e.uid).is_empty() and not g.effect_registry.status_targets.has(e.uid),"Removal clears identity and effects")
	g._remove_enemy(other)
	check(g.effect_registry.bleed_targets.is_empty() and g.effect_registry.active_statuses().is_empty(),"Effect target removed")
	var scheduler = Scheduler.new()
	var events: Array = [{"at":2.0,"id":1},{"at":3.0,"id":2},{"at":1.0,"id":3},{"at":2.0,"id":4}]
	var due = scheduler.take_due(events,2.0)
	check(due.map(func(x): return x.id)==[4,3,1],"Due events preserve reverse insertion order")
	check(events.map(func(x): return x.id)==[2],"Future events retain order")
	check(scheduler.take_due(events,2.99).is_empty(),"Deadline skip")
	check(scheduler.take_due(events,3.0).size()==1 and events.is_empty(),"Remaining event drained")
	g._prepare(false)
	check(g.heroes.is_empty() and g.enemies.is_empty() and g.entity_registry.heroes.is_empty() and g.effect_registry.bleed_targets.is_empty() and g.next_uid==1,"Attempt reset")
	g.shutdown()
	if failures.is_empty():
		print("Engine v1.23 lifecycle and state verification passed")
		quit(0)
	else:
		print(failures)
		quit(1)
