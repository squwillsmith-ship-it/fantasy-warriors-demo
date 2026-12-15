extends RefCounted
const EnemyState = preload("res://core/entities/enemy_state.gd")
var at: float
var target: EnemyState
var damage: float
var hero: String
var owner: int

func _init(deadline: float, victim: EnemyState, amount: float, class_id: String, source_id: int):
	at = deadline
	target = victim
	damage = amount
	hero = class_id
	owner = source_id
