## The run in progress, saved to user://run.json after every action (GDD section 10) and deleted when
## the run ends. Loading rolls the night map from the seed again, so the shop and waves come back the same.
class_name RunSave
extends RefCounted

const PATH := "user://run.json"
const VERSION: int = 1


static func exists(path: String = PATH) -> bool:
	return FileAccess.file_exists(path)


static func save(run: RunState, path: String = PATH) -> void:
	var d: Dictionary = run.to_dict()
	d["version"] = VERSION
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("RunSave: can't write %s" % path)
		return
	f.store_string(JSON.stringify(d, "", false))


## The saved run, or null when there is none (or it can't be read).
static func load_run(content: ContentSet, path: String = PATH) -> RunState:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK or not (json.data is Dictionary):
		return null
	var run: RunState = RunState.from_dict(content, json.data)
	return null if run.is_over() else run


static func delete(path: String = PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
