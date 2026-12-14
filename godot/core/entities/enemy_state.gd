extends "res://core/entities/actor_state.gd"
var max_hp: float
var damage: float
var speed: float
var period: float
var boss: bool
var stage: int
var kind: String
var elite: bool
var mutated: bool
var generated: bool
var phase: int = 1
var next_ability: float
var first_shield: bool
var ethereal: bool
const ENEMY_FIELDS = ["max_hp","damage","speed","period","boss","stage","kind","elite","mutated","generated","phase","next_ability","first_shield","ethereal"]

func _init(stats: Dictionary,position: Vector2,is_boss: bool,enemy_kind: String,identity: int,family: int,now: float,delay: float,is_elite: bool,is_generated: bool):
	p = position
	uid = identity
	hp = float(stats.hp)
	max_hp = hp
	damage = float(stats.damage)
	speed = float(stats.speed)
	period = float(stats.attackPeriod)
	cd = float(stats.get("firstDelay",0.65))
	boss = is_boss
	stage = family
	kind = "boss" if boss else enemy_kind
	elite = is_elite
	mutated = enemy_kind=="mutated"
	generated = is_generated
	next_ability = now+delay
	first_shield = stage==5 and not boss and not elite and not generated
	ethereal = stage==8 and not boss and not elite and not generated

func has_core(key: String) -> bool:
	return key in ENEMY_FIELDS or super.has_core(key)
