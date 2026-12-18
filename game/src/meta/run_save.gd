## The run in progress, saved to user://run.json after every action (GDD section 10) and deleted when
## the run ends. Loading rolls the night map from the seed again, so the shop and waves come back the same.
## Writes are safe from crashes (SafeFile: temp file, then rename, with a .bak to fall back on).
class_name RunSave
extends RefCounted

const PATH := "user://run.json"
## 2: a fight in progress (NightState.fight_started), the play log, Train recruit's short copies.
const VERSION: int = 2


static func exists(path: String = PATH) -> bool:
	return SafeFile.exists(path)


static func save(run: RunState, path: String = PATH) -> void:
	var d: Dictionary = run.to_dict()
	d["version"] = VERSION
	SafeFile.write_json(path, d)


## The saved run, or null when there is none (or no copy of it can be read).
static func load_run(content: ContentSet, path: String = PATH) -> RunState:
	var data: Variant = SafeFile.read_json(path)
	if not (data is Dictionary):
		return null
	var d: Dictionary = data
	if int(d.get("version", 1)) > VERSION:
		push_warning("RunSave: %s is from a newer build (version %d), loading what this build knows" % [path, int(d.get("version", 1))])
	var run: RunState = RunState.from_dict(content, d)
	return null if run.is_over() else run


static func delete(path: String = PATH) -> void:
	SafeFile.delete(path)
