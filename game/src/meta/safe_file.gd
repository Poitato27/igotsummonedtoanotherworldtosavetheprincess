## Save files that survive a crash or power loss mid-write (GDD section 10): JSON is written to
## "<path>.tmp" first, the old file becomes "<path>.bak", then the new one takes its name. Reading tries
## the file, then the .tmp, then the .bak, and takes the first that parses as a Dictionary.
class_name SafeFile
extends RefCounted


## Writes `data` as JSON. Returns false when the file can't be written.
static func write_json(path: String, data: Dictionary, indent: String = "") -> bool:
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SafeFile: can't write %s" % tmp)
		return false
	f.store_string(JSON.stringify(data, indent, false))
	f.flush()
	f.close()
	var bak: String = path + ".bak"
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(path, bak)
	var err: Error = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		push_warning("SafeFile: can't rename %s (%s)" % [tmp, error_string(err)])
		return false
	return true


## The saved Dictionary, or null when no copy of the file can be read.
static func read_json(path: String) -> Variant:
	# A .tmp is only left without the main file when a save stopped between its two renames, and then it
	# is complete and newer than the .bak.
	for p: String in [path, path + ".tmp", path + ".bak"]:
		var d: Variant = _parse(p)
		if d != null:
			if p != path:
				push_warning("SafeFile: %s was broken or missing, loaded %s" % [path, p])
			return d
	return null


## True when the file or one of its copies is there.
static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + ".tmp")


## Deletes the file and its copies.
static func delete(path: String) -> void:
	for p: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


static func _parse(p: String) -> Variant:
	if not FileAccess.file_exists(p):
		return null
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK or not (json.data is Dictionary):
		return null
	return json.data
