extends RefCounted
const EnemyState = preload("res://core/entities/enemy_state.gd")
# Ordered subsets of enemies carrying continuous effects.
# Entity UIDs are allocated in append order; fixture reconciliation records
# explicit array order so deterministic tests can reorder actors safely.
var status_targets: Dictionary = {}
var bleed_targets: Dictionary = {}
var fixture_order: Dictionary = {}
var status_dirty: bool = true
var bleed_dirty: bool = true
var cached_status: Array = []
var cached_bleed: Array = []

func clear() -> void:
	status_targets.clear()
	bleed_targets.clear()
	fixture_order.clear()
	status_dirty = true
	bleed_dirty = true
	cached_status = []
	cached_bleed = []

func refresh(actor: EnemyState) -> void:
	if actor.statuses.is_empty():
		if status_targets.erase(actor.uid):
			status_dirty = true
	elif not status_targets.has(actor.uid) or status_targets[actor.uid] != actor:
		status_targets[actor.uid] = actor
		status_dirty = true
	if actor.bleeds.is_empty():
		if bleed_targets.erase(actor.uid):
			bleed_dirty = true
	elif not bleed_targets.has(actor.uid) or bleed_targets[actor.uid] != actor:
		bleed_targets[actor.uid] = actor
		bleed_dirty = true

func remove(uid: int) -> void:
	if status_targets.erase(uid):
		status_dirty = true
	if bleed_targets.erase(uid):
		bleed_dirty = true
	fixture_order.erase(uid)

func reconcile(enemies: Array) -> void:
	clear()
	# Rebuild from externally edited fixtures. Avoid dispatching refresh/erase
	# twice per actor when starting from empty sets.
	for i in range(enemies.size()):
		var actor: EnemyState = enemies[i]
		fixture_order[actor.uid] = i
		if not actor.statuses.is_empty():
			status_targets[actor.uid] = actor
		if not actor.bleeds.is_empty():
			bleed_targets[actor.uid] = actor

func ordered(targets: Dictionary) -> Array:
	var result = targets.values()
	result.sort_custom(func(a,b):
		return fixture_order.get(a.uid,a.uid) < fixture_order.get(b.uid,b.uid))
	return result

func active_statuses() -> Array:
	if status_dirty:
		cached_status = ordered(status_targets)
		status_dirty = false
	return cached_status

func active_bleeds() -> Array:
	if bleed_dirty:
		cached_bleed = ordered(bleed_targets)
		bleed_dirty = false
	return cached_bleed
