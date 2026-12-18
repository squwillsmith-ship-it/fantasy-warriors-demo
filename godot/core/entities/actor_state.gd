extends RefCounted
# Combat state is declared on ActorState, HeroState and EnemyState.
# read_field accepts Dictionary sentinels and non-actor auxiliary records while
# actual entities have no generic extension bag.
var uid: int
var p: Vector2
var hp: float
var cd: float
var radius: float = 0.35
var velocity: Vector2 = Vector2.ZERO
const FIELDS = ["uid","p","hp","cd","radius","velocity"]

func has_core(key: String) -> bool:
	return key in FIELDS

func read(key: Variant,fallback: Variant=null) -> Variant:
	var name = str(key)
	return get(name) if has_core(name) else fallback

func has(key: Variant) -> bool:
	return has_core(str(key))

func erase(_key: Variant) -> bool:
	return false

func is_empty() -> bool:
	return false

static func read_field(record: Variant,key: Variant,fallback: Variant=null) -> Variant:
	if record is Dictionary:
		return record.get(key,fallback)
	if record==null:
		return fallback
	return record.read(key,fallback)
