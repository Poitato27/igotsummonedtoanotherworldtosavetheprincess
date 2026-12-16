## Reads the game's words from writing/*.csv (see writing/README.md). Rows are Dictionaries by header.
## Files are cached; a missing file gives no rows, so the game still runs with plain fallbacks.
class_name WritingTable
extends RefCounted

const DIR: String = "res://writing/"

static var _cache: Dictionary[String, Array] = {}


static func rows(file: String) -> Array[Dictionary]:
	if not _cache.has(file):
		var out: Array[Dictionary] = []
		var f := FileAccess.open(DIR + file, FileAccess.READ)
		if f != null:
			var header: PackedStringArray = f.get_csv_line()
			while not f.eof_reached():
				var line: PackedStringArray = f.get_csv_line()
				if line.size() < 2:
					continue
				var d: Dictionary = {}
				for i: int in header.size():
					d[header[i]] = line[i] if i < line.size() else ""
				out.append(d)
		_cache[file] = out
	var res: Array[Dictionary] = []
	res.assign(_cache[file])
	return res


## The first row whose `column` equals `value` ({} if none).
static func find(file: String, column: String, value: String) -> Dictionary:
	for r: Dictionary in rows(file):
		if str(r.get(column, "")) == value:
			return r
	return {}


static func all_where(file: String, column: String, value: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in rows(file):
		if str(r.get(column, "")) == value:
			out.append(r)
	return out


## A one-line tip from writing/tips.csv.
static func tip(id: String) -> String:
	return str(find("tips.csv", "id", id).get("text", ""))
