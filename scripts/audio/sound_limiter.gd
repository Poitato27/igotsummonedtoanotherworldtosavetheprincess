## Stops one sound from piling up: at most `max` copies playing at once, and at least `gap_ms` between
## two starts. In a big fight 20 units can hit in the same frame; without this the hits turn into noise
## and get very loud. Pure logic (the caller passes the clock), so tests can check it.
class_name SoundLimiter
extends RefCounted

## id -> end times (ms) of the copies still playing.
var _playing: Dictionary[String, PackedInt64Array] = {}
var _last_start: Dictionary[String, int] = {}


func allow(id: String, now_ms: int, max_voices: int, gap_ms: int, length_ms: int) -> bool:
	if _last_start.has(id) and now_ms - _last_start[id] < gap_ms:
		return false
	var ends: PackedInt64Array = _playing.get(id, PackedInt64Array())
	var still := PackedInt64Array()
	for e: int in ends:
		if e > now_ms:
			still.append(e)
	if still.size() >= max_voices:
		_playing[id] = still
		return false
	still.append(now_ms + maxi(1, length_ms))
	_playing[id] = still
	_last_start[id] = now_ms
	return true


func playing(id: String, now_ms: int) -> int:
	var n: int = 0
	for e: int in _playing.get(id, PackedInt64Array()):
		if e > now_ms:
			n += 1
	return n


func clear() -> void:
	_playing.clear()
	_last_start.clear()
