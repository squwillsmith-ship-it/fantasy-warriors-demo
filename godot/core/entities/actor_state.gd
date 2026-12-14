extends RefCounted
# Stable identity and hot-path fields are typed. Optional class mechanics live in extras
# until their dedicated status/state components replace the compatibility keys.
var uid: int
var p: Vector2
var hp: float
var cd: float
var extras: Dictionary = {}
const FIELDS = ["uid","p","hp","cd"]

func has_core(key: String) -> bool:
	return key in FIELDS

func _get(property: StringName) -> Variant:
	return extras.get(str(property))

func _set(property: StringName,value: Variant) -> bool:
	extras[str(property)] = value
	return true

func read(key: Variant,fallback: Variant=null) -> Variant:
	var name = str(key)
	if has_core(name):
		return get(name)
	return extras.get(name,fallback)

func has(key: Variant) -> bool:
	return has_core(str(key)) or extras.has(str(key))

func erase(key: Variant) -> bool:
	return extras.erase(str(key))

func is_empty() -> bool:
	return false

# Transitional sentinel / auxiliary record adapter. No duplicate actor state.
static func read_field(record: Variant,key: Variant,fallback: Variant=null) -> Variant:
	if record is Dictionary:
		return record.get(key,fallback)
	if record==null:
		return fallback
	return record.read(key,fallback)
