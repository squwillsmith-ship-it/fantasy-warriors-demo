extends RefCounted
# Broad phase only. Keep persistent buckets; synchronize at existing phase
# boundaries and preserve original array order for every candidate query.
const ActorState = preload("res://core/entities/actor_state.gd")
const CELL = 4.0
const MIN_GRID = 20
var cells: Dictionary = {}
var entries: Dictionary = {}
var locations: Dictionary = {}
var order: Dictionary = {}
var source: Array = []
var query_buffer: Array = []
var enabled: bool = false

func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))

func _detach(uid: int) -> void:
	if not locations.has(uid):
		return
	var key: Vector2i = locations[uid]
	var bucket: Array = cells[key]
	bucket.erase(entries[uid])
	if bucket.is_empty():
		cells.erase(key)
	locations.erase(uid)

func _attach(actor: ActorState, key: Vector2i) -> void:
	if not cells.has(key):
		cells[key] = []
	cells[key].append(actor)
	locations[actor.uid] = key

func rebuild(items: Array) -> void:
	source = items
	query_buffer.clear()
	var next_enabled = items.size() >= MIN_GRID
	if enabled != next_enabled:
		cells.clear()
		locations.clear()
	enabled = next_enabled
	order.clear()
	for i in range(items.size()):
		var actor: ActorState = items[i]
		var uid: int = actor.uid
		order[uid] = i
		if entries.has(uid) and entries[uid] != actor:
			_detach(uid)
		entries[uid] = actor
		if enabled:
			var key = cell(actor.p)
			if not locations.has(uid):
				_attach(actor,key)
			elif locations[uid] != key:
				_detach(uid)
				_attach(actor,key)
	for uid in entries.keys():
		if not order.has(uid):
			_detach(uid)
			entries.erase(uid)

func moved(actor: ActorState) -> void:
	if not enabled or not locations.has(actor.uid):
		return
	var uid: int = actor.uid
	var key = cell(actor.p)
	if locations[uid] == key:
		return
	_detach(uid)
	_attach(actor,key)

func lookup(uid: int):
	return entries.get(uid,{})

func query(bounds: Rect2) -> Array:
	return query_into(bounds,[])

# Ephemeral candidates: consume before the next query on this index.
func query_reuse(bounds: Rect2) -> Array:
	query_buffer.clear()
	return query_into(bounds,query_buffer)

func query_into(bounds: Rect2,result: Array) -> Array:
	if not enabled:
		return source
	var first = cell(bounds.position)
	var last = cell(bounds.end)
	if (last.x-first.x+1)*(last.y-first.y+1)>=cells.size()*3:
		return source
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var key = Vector2i(x,y)
			if cells.has(key):
				result.append_array(cells[key])
	result.sort_custom(func(a,b): return order[int(a.uid)]<order[int(b.uid)])
	return result

# Count only matching candidates up to a saturation cap. Unlike query(), no
# result array or order sort is needed when only the count matters.
func count_radius(p: Vector2,r: float,predicate: Callable,cap: int) -> int:
	var extent = Vector2(r,r)
	var first = cell(p-extent)
	var last = cell(p+extent)
	var count: int = 0
	if not enabled or (last.x-first.x+1)*(last.y-first.y+1)>=cells.size()*3:
		for actor in source:
			if predicate.call(actor) and p.distance_to(actor.p)<=r:
				count += 1
				if count>=cap:
					return count
		return count
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var key = Vector2i(x,y)
			if not cells.has(key):
				continue
			for actor in cells[key]:
				if predicate.call(actor) and p.distance_to(actor.p)<=r:
					count += 1
					if count>=cap:
						return count
	return count

func radius(p: Vector2,r: float) -> Array:
	var extent = Vector2(r,r)
	return query(Rect2(p-extent,extent*2.0))

func radius_reuse(p: Vector2,r: float) -> Array:
	var extent = Vector2(r,r)
	return query_reuse(Rect2(p-extent,extent*2.0))
