extends RefCounted
# Commit a complete JSON document via a same-directory temporary file; retain last good save.
func _decode_file(path: String):
	if not FileAccess.file_exists(path):
		return null
	var parser = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:
		return null
	var data = parser.data
	if not data is Dictionary or data.get("schema",0)!=1:
		return null
	for key in ["owned","legacy_owned","gateways","pity","pack_opens","attempted_stages","discovered_heroes","owned_skins","spell_loadout","run_clears"]:
		if data.has(key) and not data[key] is Array:
			return null
	for key in ["class_kills","preparation","endless_last"]:
		if data.has(key) and not data[key] is Dictionary:
			return null
	return data
func decode(path: String):
	flush()
	return _decode_file(path)

func read(path: String):
	flush()
	var current = _decode_file(path)
	if current!=null:
		return current
	return _decode_file(path+".bak")
func _write_file(path: String,encoded: String) -> bool:
	var tmp = path+".tmp"
	var file = FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(encoded)
	file.flush()
	var error = file.get_error()
	file.close()
	if error!=OK or _decode_file(tmp)==null:
		return false
	var absolute = ProjectSettings.globalize_path(path)
	var temp_absolute = ProjectSettings.globalize_path(tmp)
	if _decode_file(path)!=null:
		# Only overwrite a backup with a verified current save.
		if DirAccess.copy_absolute(absolute,absolute+".bak")!=OK:
			return false
	if DirAccess.rename_absolute(temp_absolute,absolute)!=OK:
		return false
	return true

# One ordered writer per profile. Only routine battle checkpoints are asynchronous.
# Transaction barriers (purchase, deploy, outcome, prestige, quit) drain this queue.
var worker: Thread
var pending: Dictionary = {}
var active_path = ""
var last_result = true

func _start_job(job: Dictionary) -> bool:
	active_path = str(job.path)
	worker = Thread.new()
	var result = worker.start(_write_file.bind(active_path,str(job.encoded)))
	if result!=OK:
		worker = null
		# Safe fallback on a platform without a usable worker.
		last_result = _write_file(active_path,str(job.encoded))
		return last_result
	return true

func poll() -> bool:
	if worker!=null and not worker.is_alive():
		last_result = bool(worker.wait_to_finish())
		worker = null
	if worker==null and not pending.is_empty():
		var job = pending
		pending = {}
		_start_job(job)
	return last_result

func submit(path: String,payload: Dictionary) -> bool:
	if worker!=null and active_path!=path:
		flush()
	var job = {"path":path,"encoded":JSON.stringify(payload)}
	# Replace only the not-yet-started checkpoint. Never reorder committed snapshots.
	pending = job
	return poll()

func flush() -> bool:
	if worker!=null:
		last_result = bool(worker.wait_to_finish())
		worker = null
	if not pending.is_empty():
		var job = pending
		pending = {}
		# On a barrier it is cheaper to commit the latest snapshot on this thread.
		last_result = _write_file(str(job.path),str(job.encoded))
	return last_result

func write(path: String,payload: Dictionary) -> bool:
	# A newer synchronous transaction supersedes every older checkpoint.
	flush()
	last_result = _write_file(path,JSON.stringify(payload))
	return last_result
