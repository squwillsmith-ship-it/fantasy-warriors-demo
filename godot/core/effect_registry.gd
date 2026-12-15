extends RefCounted
# Ordered subsets of enemies carrying continuous effects.
# Entity UIDs are allocated in append order; fixture reconciliation records
# explicit array order so deterministic tests can reorder actors safely.
var status_targets: Dictionary = {}
var bleed_targets: Dictionary = {}
var fixture_order: Dictionary = {}

func clear() -> void:
	status_targets.clear()
	bleed_targets.clear()
	fixture_order.clear()

func refresh(actor) -> void:
	if actor.statuses.is_empty():
		status_targets.erase(actor.uid)
	else:
		status_targets[actor.uid] = actor
	if actor.bleeds.is_empty():
		bleed_targets.erase(actor.uid)
	else:
		bleed_targets[actor.uid] = actor

func remove(uid: int) -> void:
	status_targets.erase(uid)
	bleed_targets.erase(uid)
	fixture_order.erase(uid)

func reconcile(enemies: Array) -> void:
	clear()
	for i in range(enemies.size()):
		var actor = enemies[i]
		fixture_order[actor.uid] = i
		refresh(actor)

func ordered(targets: Dictionary) -> Array:
	var result = targets.values()
	result.sort_custom(func(a,b):
		return fixture_order.get(a.uid,a.uid) < fixture_order.get(b.uid,b.uid))
	return result
