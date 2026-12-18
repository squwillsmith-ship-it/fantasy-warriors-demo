extends RefCounted
# Per-actor visual state; never writes simulation fields.
var poses: Dictionary = {}
func pose(actor,hero: bool,now: float,visual_serial: int) -> Dictionary:
	var key: int = actor.uid
	var prev: Dictionary = poses.get(key,{})
	var moved = not prev.is_empty() and actor.p.distance_squared_to(prev.get("p",actor.p))>0.00001
	var facing: int = int(prev.get("facing",1))
	if moved and absf(actor.p.x-float(prev.p.x))>0.001:
		facing = 1 if actor.p.x>prev.p.x else -1
	var attacks: int = actor.basic_count if hero else 0
	var casts: int = actor.casts if hero else 0
	var attack_until: float = float(prev.get("attack_until",-1.0))
	var cast_until: float = float(prev.get("cast_until",-1.0))
	var hurt_until: float = float(prev.get("hurt_until",-1.0))
	if not prev.is_empty():
		if attacks>int(prev.get("attacks",0)) or actor.cd>float(prev.get("cd",actor.cd))+0.08:
			attack_until = now+0.18
		if casts>int(prev.get("casts",0)):
			cast_until = now+0.35
		if actor.hp<float(prev.get("hp",actor.hp))-0.001:
			hurt_until = now+0.12
	var phase: int = 0 if hero else int(actor.phase)
	var phase_until: float = float(prev.get("phase_until",-1.0))
	if not prev.is_empty() and phase!=int(prev.get("phase",phase)):
		phase_until = now+0.45
	var moving_until: float = now+0.13 if moved else float(prev.get("moving_until",-1.0))
	var frame: int = int(now*3.0+actor.uid)%2
	if now<moving_until:
		frame = 2+int(now*8.0+actor.uid)%2 if hero else 2
	if hero and actor.windup>0.0:
		frame = 4
	if now<attack_until:
		frame = 4 if hero else 3
	if hero and now<cast_until:
		frame = 5
	if now<hurt_until:
		frame = 6 if hero else 4
	if not hero and now<phase_until:
		frame = 7
	var record = {"p":actor.p,"facing":facing,"attacks":attacks,"casts":casts,"cd":actor.cd,"hp":actor.hp,"attack_until":attack_until,"cast_until":cast_until,"hurt_until":hurt_until,"moving_until":moving_until,"frame":frame,"seen":now,"serial":visual_serial,"hero":hero,"phase":phase,"phase_until":phase_until}
	poses[key] = record
	return record

