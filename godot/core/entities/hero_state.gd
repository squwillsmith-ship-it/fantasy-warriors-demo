extends "res://core/entities/actor_state.gd"
var base: Dictionary
var charge: float = 0.0
var combo: int = 0
var shield: float = 0.0
var shield_until: float = 0.0
var frenzy_until: float = 0.0
var invisible_until: float = 0.0
var blessing_until: float = 0.0
var sanctuary_until: float = 0.0
var sanctuary_tick: float = 0.0
var bear_until: float = 0.0
var beam_target: int = -1
var beam_time: float = 0.0
var beam_clock: float = 0.0
var summon: String = ""
var expires: float = INF
const HERO_FIELDS = ["base","charge","combo","shield","shield_until","frenzy_until","invisible_until","blessing_until","sanctuary_until","sanctuary_tick","bear_until","beam_target","beam_time","beam_clock","summon","expires"]

func _init(definition: Dictionary,position: Vector2,identity: int):
	base = definition
	p = position
	uid = identity
	hp = float(base.hp)
	cd = 0.0

func has_core(key: String) -> bool:
	return key in HERO_FIELDS or super.has_core(key)
