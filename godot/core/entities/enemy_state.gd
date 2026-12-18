extends "res://core/entities/actor_state.gd"
var max_hp: float
var first_delay: float = 0.65
var in_attack_range: bool = false
var approach_axis: int = -1
var approach_sign: float = 1.0
var wraith_blocked_time: float = 0.0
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
var owner: int = -1
var expires: float = INF
var expired: bool = false
var faction: bool = false
var faction_index: int = -1
var capturing: int = 0
var last_hero: String = ""
var last_owner: int = -1
var last_kind: String = ""
var direct_hits: Dictionary = {}
var statuses: Array = []
var bleeds: Array = []
var doom_marks: Array = []
var bounty_marks: Array = []
var no_burn_burst: bool = false
var no_bleed_burst: bool = false
var no_doom_proc: bool = false
var stun: float = 0.0
var bash_until: float = 0.0
var weak_until: float = 0.0
var weak_amount: float = 0.15
var priest_brand_until: float = 0.0
var beast_focus: float = 0.0
var ritual_until: float = 0.0
var ritual_at: float = 0.0
var vulnerable_until: float = 0.0
var dash_ready: float = 0.0
var bomb_at: float = 0.0
var teleport_at: float = 0.0
var teleport_hero: int = -1
var signature: Dictionary = {}
var next_signature: float = INF
var slam_at: float = 0.0
const ENEMY_FIELDS = ["max_hp","damage","speed","period","boss","stage","kind","elite","mutated","generated","phase","next_ability","first_shield","ethereal","owner","expires","expired","faction","faction_index","capturing","last_hero","last_owner","last_kind","direct_hits","statuses","bleeds","doom_marks","bounty_marks","no_burn_burst","no_bleed_burst","no_doom_proc","stun","bash_until","weak_until","weak_amount","priest_brand_until","beast_focus","ritual_until","ritual_at","vulnerable_until","dash_ready","bomb_at","teleport_at","teleport_hero","signature","next_signature","slam_at"]

func _init(stats: Dictionary,position: Vector2,is_boss: bool,enemy_kind: String,identity: int,family: int,now: float,delay: float,is_elite: bool,is_generated: bool):
	p = position
	uid = identity
	hp = float(stats.hp)
	max_hp = hp
	damage = float(stats.damage)
	speed = float(stats.speed)
	period = float(stats.attackPeriod)
	first_delay = float(stats.get("firstDelay",0.65))
	cd = first_delay
	radius = 0.75 if is_boss else (0.48 if is_elite else 0.35)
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

# Rebirth clears phase-specific control and vulnerability state.
const RESET_DEFAULTS = {"stun":0.0,"bash_until":0.0,"weak_until":0.0,"weak_amount":0.15,"priest_brand_until":0.0,"beast_focus":0.0,"ritual_until":0.0,"ritual_at":0.0,"vulnerable_until":0.0}
func has(key: Variant) -> bool:
	var name = str(key)
	if RESET_DEFAULTS.has(name):
		return get(name)!=RESET_DEFAULTS[name]
	return super.has(key)

func erase(key: Variant) -> bool:
	var name = str(key)
	if not RESET_DEFAULTS.has(name):
		return false
	set(name,RESET_DEFAULTS[name])
	return true
