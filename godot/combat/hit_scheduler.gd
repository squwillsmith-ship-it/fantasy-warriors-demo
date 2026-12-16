extends RefCounted
# Deadline gate for discrete delayed damage. When due, the caller processes
# events in the original reverse insertion order, not deadline order.
# Continuous damage and existing combat phase ordering are unchanged.
var next_at: float = INF
var known_size: int = -1
var empty_due: Array = []

func invalidate() -> void:
	known_size = -1

func should_process(events: Array, now: float) -> bool:
	if events.size() != known_size:
		known_size = events.size()
		next_at = INF
		for event in events:
			next_at = minf(next_at,float(event.at))
	if now < next_at:
		return false
	invalidate()
	return not events.is_empty()

# Drain due events in reverse insertion order, exactly as the original loop.
# Compact the remaining queue in place instead of repeatedly shifting it.
func take_due(events: Array, now: float) -> Array:
	if not should_process(events,now):
		return empty_due
	var due: Array = []
	var write: int = 0
	for event in events:
		if float(event.at) <= now:
			due.append(event)
		else:
			events[write] = event
			write += 1
	events.resize(write)
	due.reverse()
	return due
