extends RefCounted
# Identity lookup is independent of the ordered simulation arrays.
# UIDs are unique within an attempt and reset only with the registry.
const ActorState = preload("res://core/entities/actor_state.gd")
var heroes: Dictionary = {}
var enemies: Dictionary = {}

func clear() -> void:
	heroes.clear()
	enemies.clear()

func add_hero(actor: ActorState) -> void:
	heroes[actor.uid] = actor

func add_enemy(actor: ActorState) -> void:
	enemies[actor.uid] = actor

func remove_hero(uid: int) -> void:
	heroes.erase(uid)

func remove_enemy(uid: int) -> void:
	enemies.erase(uid)

func hero(uid: int):
	return heroes.get(uid,{})

func enemy(uid: int):
	return enemies.get(uid,{})

# Fixtures may edit the ordered arrays directly. Reconcile at the tick boundary.
func reconcile(hero_order: Array,enemy_order: Array) -> void:
	clear()
	for actor in hero_order:
		add_hero(actor)
	for actor in enemy_order:
		add_enemy(actor)
