extends "res://core/entities/actor_state.gd"
var base: Dictionary
var windup: float = 0.0
var windup_target: int = -1
var patrol_active: bool = false
var patrol_has_goal: bool = false
var patrol_center: Vector2
var patrol_goal: Vector2
var patrol_phase: float = 0.0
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
var target_uid: int = -1
var owner: int = -1
var owner_hero: String = ""
var temporary_army: bool = false
var casts: int = 0
var basic_count: int = 0
var rescues: int = 0
var capture: Dictionary = {}
var rescue_until: float = 0.0
var aegis_guard_until: float = 0.0
var aegis_owner: int = -1
var bash_shield: bool = false
var dragonheart: bool = false
var final_stand: bool = false
var primal_instinct: bool = false
var resurrected: bool = false
var next_patch: bool = false
var bear_active: bool = false
var bear_kills: int = 0
var bear_extra: float = 0.0
var blessed_kills: int = 0
var frenzy_extra: float = 0.0
var doom_stacks: int = 0
var doom_bonus: float = 0.0
var demon: bool = false
var werewolf: bool = false
var whip_boost: bool = false
var enlightened_until: float = 0.0
var sanctuary_active: bool = false
var root_until: float = 0.0
var control_until: float = 0.0
var control_angle: float = 0.0
var covenant_owner: int = -1
var covenant_until: float = 0.0
var next_breath: float = 0.0
var hounds_summoned: int = 0
var undead_raised: int = 0
var army_called: bool = false
var last_counter: float = -INF
var last_doom_charge: float = -INF
const HERO_FIELDS = ["base","charge","combo","shield","shield_until","frenzy_until","invisible_until","blessing_until","sanctuary_until","sanctuary_tick","bear_until","beam_target","beam_time","beam_clock","summon","expires","target_uid","owner","owner_hero","temporary_army","casts","basic_count","rescues","capture","rescue_until","aegis_guard_until","aegis_owner","bash_shield","dragonheart","final_stand","primal_instinct","resurrected","next_patch","bear_active","bear_kills","bear_extra","blessed_kills","frenzy_extra","doom_stacks","doom_bonus","demon","werewolf","whip_boost","enlightened_until","sanctuary_active","root_until","control_until","control_angle","covenant_owner","covenant_until","next_breath","hounds_summoned","undead_raised","army_called","last_counter","last_doom_charge"]

func _init(definition: Dictionary,position: Vector2,identity: int):
	base = definition
	radius = 0.45 if str(base.id) in ["dragonkin","paladin","barbarian"] else 0.35
	p = position
	uid = identity
	hp = float(base.hp)
	cd = 0.0

func has_core(key: String) -> bool:
	return key in HERO_FIELDS or super.has_core(key)
