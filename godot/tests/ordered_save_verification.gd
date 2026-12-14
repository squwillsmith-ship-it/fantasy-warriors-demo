extends SceneTree
# Disk-only test with an isolated path. Exercises queue ordering, immutable snapshots,
# shutdown barrier, backup recovery and a failed background write.
const PATH = "user://ordered_save_verification.json"
var failures: Array = []
func _initialize():
	call_deferred("_run")
func check(ok: bool,detail: String):
	if not ok:
		failures.append(detail)
		push_error(detail)
func cleanup():
	for suffix in ["",".tmp",".bak"]:
		if FileAccess.file_exists(PATH+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+suffix))
func _run():
	cleanup()
	var io = load("res://scripts/save_io.gd").new()
	check(io.write(PATH,{"schema":1,"renown":0,"owned":[]}),"Initial durable checkpoint")
	var payload = {"schema":1,"renown":1,"owned":["first"]}
	check(io.submit(PATH,payload),"Background submit")
	payload.owned.append("mutated after submit")
	check(io.flush(),"Commit initial async checkpoint")
	check(io.read(PATH).owned==["first"],"Snapshot is immutable")
	for i in range(2,101):
		payload = {"schema":1,"renown":i,"owned":[]}
		io.submit(PATH,payload)
	check(io.flush(),"Drain latest checkpoint")
	check(io.read(PATH).renown==100,"Latest checkpoint wins")
	io.submit(PATH,{"schema":1,"renown":101})
	io.submit(PATH,{"schema":1,"renown":102})
	check(io.write(PATH,{"schema":1,"renown":103}),"Synchronous transaction barrier")
	check(io.read(PATH).renown==103,"Older job cannot overwrite newer transaction")
	check(io.decode(PATH+".bak")!=null,"Previous valid backup retained")
	var invalid = "user://missing_save_directory_for_verification/test.json"
	io.submit(invalid,{"schema":1,"renown":104})
	check(not io.flush(),"Background failure propagated")
	check(io.write(PATH,{"schema":1,"renown":105}),"Writer recovers after failure")
	check(io.read(PATH).renown==105,"Recovery writes latest state")
	var g = load("res://core/battle_world.gd").new()
	g.verification_mode = true
	g.simulation_mode = true
	g.initialize_catalogue()
	g.initialize_session()
	g.verification_mode = false
	g.save_path = PATH
	g.mode = "battle"
	g.renown = 106
	g._flush_progress(true)
	g.renown = 107
	g._flush_progress(true)
	g.shutdown()
	check(g.save_io.read(PATH).renown==107,"World shutdown drains queued checkpoint")
	g.verification_mode = true
	cleanup()
	if failures.is_empty():
		print("Ordered save verification passed")
		quit(0)
	else:
		print("Ordered save failures: ",failures)
		quit(1)
