extends RefCounted
var owner: int
var hero: String
var kind: String
var left: float
var dps: float

func _init(source_id: int,class_id: String,effect_kind: String,duration: float,damage_per_second: float):
	owner = source_id
	hero = class_id
	kind = effect_kind
	left = duration
	dps = damage_per_second
