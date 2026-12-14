extends RefCounted
var p: Vector2
var v: Vector2
var damage: float
var remaining: int
var splash: float
var hits: Array[int] = []
var splash_hits: Array[int] = []

func _init(position: Vector2,velocity: Vector2,power: float,pierces: int,splash_ratio: float):
	p = position
	v = velocity
	damage = power
	remaining = pierces
	splash = splash_ratio
