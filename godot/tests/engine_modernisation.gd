extends SceneTree
# Focused verification independent of artwork and persistent profiles.
const ActorState = preload("res://core/entities/actor_state.gd")
const Registry = preload("res://core/entity_registry.gd")
const Index = preload("res://scripts/combat_index.gd")
const Scheduler = preload("res://combat/hit_scheduler.gd")
const EnemyState = preload("res://core/entities/enemy_state.gd")
const DelayedHit = preload("res://core/entities/delayed_hit.gd")
var failures: Array[String] = []

func _initialize():
	call_deferred("_run")

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures.append(detail)
		push_error(detail)

func actor(uid: int,p: Vector2) -> ActorState:
	var result = ActorState.new()
	result.uid = uid
	result.p = p
	result.hp = 100.0
	return result

func narrow(items: Array,p: Vector2,r: float) -> Array:
	var result: Array = []
	for a in items:
		if p.distance_to(a.p) <= r:
			result.append(a.uid)
	return result

func _run() -> void:
	var registry = Registry.new()
	var a = actor(1,Vector2.ZERO)
	var b = actor(2,Vector2(4,0))
	registry.add_hero(a)
	registry.add_enemy(b)
	check(registry.hero(1)==a and registry.enemy(2)==b,"Direct UID lookup")
	registry.remove_enemy(2)
	check(registry.enemy(2).is_empty(),"Removed UID absent")
	registry.reconcile([b],[a])
	check(registry.hero(1).is_empty() and registry.hero(2)==b and registry.enemy(1)==a,"Fixture reconciliation")
	registry.clear()
	check(registry.heroes.is_empty() and registry.enemies.is_empty(),"Attempt reset")
	var index = Index.new()
	var items: Array = []
	for i in range(24):
		items.append(actor(i+10,Vector2((i%6-3)*8,(i/6-2)*8)))
	index.rebuild(items)
	check(index.enabled,"Grid activated")
	for p in [Vector2.ZERO,Vector2(-24,-16),Vector2(16,8),Vector2(-0.1,-0.1)]:
		for r in [1.0,4.0,12.0,99.0]:
			check(narrow(index.radius(p,r),p,r)==narrow(items,p,r),"Indexed radius preserves exact order")
	var moved = items[0]
	moved.p = Vector2(0.1,0.2)
	index.moved(moved)
	check(narrow(index.radius(Vector2.ZERO,1.0),Vector2.ZERO,1.0)==narrow(items,Vector2.ZERO,1.0),"Immediate relocation")
	items[1].p = Vector2(-0.1,0.0)
	index.rebuild(items)
	check(narrow(index.radius(Vector2.ZERO,1.0),Vector2.ZERO,1.0)==narrow(items,Vector2.ZERO,1.0),"Phase relocation")
	var uid: int = items[2].uid
	items[2] = actor(uid,Vector2(0.5,0.5))
	index.rebuild(items)
	check(index.lookup(uid)==items[2],"Same UID replacement")
	check(narrow(index.radius(Vector2.ZERO,1.0),Vector2.ZERO,1.0)==narrow(items,Vector2.ZERO,1.0),"Replacement bucket membership")
	items.remove_at(0)
	index.rebuild(items)
	check(index.lookup(moved.uid).is_empty(),"Removed actor no longer indexed")
	items.resize(8)
	index.rebuild(items)
	check(not index.enabled and index.radius(Vector2.ZERO,1.0)==items,"Small array fallback")
	index.rebuild([])
	check(index.entries.is_empty() and index.cells.is_empty(),"Reset clears persistent buckets")
	var queue = Scheduler.new()
	var victim = EnemyState.new({"hp":10,"damage":1,"speed":1,"attackPeriod":1},Vector2.ZERO,false,"basic",99,1,0.0,1.0,false,false)
	var hits: Array = [DelayedHit.new(3.0,victim,2.0,"priest",2),DelayedHit.new(2.0,victim,1.0,"priest",2)]
	check(not queue.should_process(hits,1.99),"Deadline gate skips future events")
	check(queue.should_process(hits,2.0),"Exact due boundary")
	hits.remove_at(1)
	check(not queue.should_process(hits,2.99),"Remaining event deadline")
	hits.clear()
	check(not queue.should_process(hits,4.0),"Cancelled events never due")
	hits.append(DelayedHit.new(5.0,victim,1.0,"priest",2))
	queue.invalidate()
	check(queue.should_process(hits,5.0),"Rescheduled deadline")
	if failures.is_empty():
		print("Engine modernisation verification passed")
		quit(0)
	else:
		print("Engine modernisation failures: ",failures)
		quit(1)
