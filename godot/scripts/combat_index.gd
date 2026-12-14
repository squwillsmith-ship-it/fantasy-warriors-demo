extends RefCounted
# Broad phase only. Results retain original array order; narrow-phase checks remain authoritative.
const CELL = 4.0
const MIN_GRID = 20
var cells: Dictionary = {}
var entries: Dictionary = {}
var locations: Dictionary = {}
var order: Dictionary = {}
var source: Array = []
var enabled = false
func cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.y/CELL))
func rebuild(items: Array):
	source = items
	cells.clear()
	entries.clear()
	locations.clear()
	order.clear()
	enabled = items.size()>=MIN_GRID
	for i in range(items.size()):
		var actor: Dictionary = items[i]
		var uid = int(actor.uid)
		entries[uid] = actor
		order[uid] = i
		if enabled:
			var key = cell(actor.p)
			locations[uid] = key
			if not cells.has(key):
				cells[key] = []
			cells[key].append(actor)
func moved(actor: Dictionary):
	if not enabled:
		return
	var uid = int(actor.uid)
	if not locations.has(uid):
		return
	var old = locations[uid]
	var key = cell(actor.p)
	if old==key:
		return
	cells[old].erase(actor)
	if cells[old].is_empty():
		cells.erase(old)
	if not cells.has(key):
		cells[key] = []
	cells[key].append(actor)
	locations[uid] = key
func lookup(uid: int) -> Dictionary:
	return entries.get(uid,{})
func query(bounds: Rect2) -> Array:
	if not enabled:
		return source
	var first = cell(bounds.position)
	var last = cell(bounds.end)
	var result: Array = []
	# Large queries often cost more to enumerate than simply scanning the array.
	if (last.x-first.x+1)*(last.y-first.y+1)>=cells.size()*3:
		return source
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var key = Vector2i(x,y)
			if cells.has(key):
				result.append_array(cells[key])
	result.sort_custom(func(a,b): return order[int(a.uid)]<order[int(b.uid)])
	return result
func radius(p: Vector2,r: float) -> Array:
	var extent = Vector2(r,r)
	return query(Rect2(p-extent,extent*2.0))
