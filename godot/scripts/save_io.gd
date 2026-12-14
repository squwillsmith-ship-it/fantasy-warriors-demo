extends RefCounted
# Commit a complete JSON document via a same-directory temporary file; retain last good save.
func decode(path: String):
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
func read(path: String):
	var current = decode(path)
	if current!=null:
		return current
	return decode(path+".bak")
func write(path: String,payload: Dictionary) -> bool:
	var tmp = path+".tmp"
	var file = FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var error = file.get_error()
	file.close()
	if error!=OK or decode(tmp)==null:
		return false
	var absolute = ProjectSettings.globalize_path(path)
	var temp_absolute = ProjectSettings.globalize_path(tmp)
	if decode(path)!=null:
		# Only overwrite a backup with a verified current save.
		if DirAccess.copy_absolute(absolute,absolute+".bak")!=OK:
			return false
	if DirAccess.rename_absolute(temp_absolute,absolute)!=OK:
		return false
	return true
