## The why line under a fight result (GDD section 5, "Fight result"): one plain sentence.
## On a loss it names something you can change; on a win it names the star. When a heroine is on the
## board, the first one (in board order) says it, with a short tail in her voice (data/text/why_voices.json).
class_name WhyLine
extends RefCounted

const VOICES := "why_voices.json"
const VOICES_PATH := "res://data/text/why_voices.json"

## The parsed why_voices.json (null when it's missing). Read here, not through StoryText, so the night rules
## never depend on the Game autoload (headless tools load them before it exists).
static var _voices: Variant = null
static var _loaded: bool = false


static func voices() -> Variant:
	if not _loaded:
		_loaded = true
		_voices = null
		if FileAccess.file_exists(VOICES_PATH):
			_voices = JSON.parse_string(FileAccess.get_file_as_string(VOICES_PATH))
	return _voices


## Tests: use this instead of the file (null = no file). reset_voices() reads the file again.
static func set_voices(d: Variant) -> void:
	_voices = d
	_loaded = true


static func reset_voices() -> void:
	_loaded = false


static func make(ns: NightState, r: FightResult) -> String:
	var line: String = _win_line(ns, r) if r.won() else _loss_line(ns, r)
	return voiced(ns.run, line, r.won())


## `line` as the first heroine on the board says it: 'Isolde: "Maren did 38% of your damage. Good work."'.
## The plain line when no heroine is on the board or her voice isn't written.
static func voiced(run: RunState, line: String, won: bool) -> String:
	var id: StringName = first_heroine(run)
	if id == &"":
		return line
	var d: Variant = voices()
	if not (d is Dictionary) or not ((d as Dictionary).get("voices") is Dictionary):
		return line
	var v: Variant = ((d as Dictionary)["voices"] as Dictionary).get(String(id), null)
	if not (v is Dictionary):
		return line
	var tail: String = String((v as Dictionary).get("win" if won else "loss", ""))
	var u: UnitData = run.content.unit_by_id(id)
	var who: String = u.short_name if u != null else String(id).capitalize()
	return "%s: \"%s%s\"" % [who, line, (" " + tail) if tail != "" else ""]


## The first heroine on the board in board order (front row first, left to right), or &"".
static func first_heroine(run: RunState) -> StringName:
	var hexes: Array = run.board.keys()
	hexes.sort()
	for h: Variant in hexes:
		var o: OwnedUnit = run.board[h]
		if o != null and o.data.is_heroine:
			return o.data.id
	return &""


static func _win_line(ns: NightState, r: FightResult) -> String:
	var u: UnitData = ns.run.content.unit_by_id(r.top_player_unit)
	if u == null or r.top_player_pm <= 0:
		return "Clean win."
	return "%s did %d%% of your damage." % [u.short_name, (r.top_player_pm + 5) / 10]


static func _loss_line(ns: NightState, r: FightResult) -> String:
	var run: RunState = ns.run
	var room: int = run.team_size() - ns.on_board_count()
	if room > 0:
		return "You had room for %d more unit%s on the board." % [room, "" if room == 1 else "s"]
	var et: EnemyTypeData = run.enemy_type_for(run.night)
	if et != null and et.target_rule == EnemyTypeData.TargetRule.BACKLINE_FIRST and r.first_fall_back:
		return "Their %s jumped your back row." % et.display_name
	if r.outcome == FightResult.Outcome.LOSS_TIME:
		return "Time ran out with %d enem%s still standing. You needed more damage." % [r.enemies_alive, "y" if r.enemies_alive == 1 else "ies"]
	for t: Dictionary in ns.active_traits():
		var td: TraitData = t["trait"]
		var count: int = t["count"]
		var next_tier: int = int(t["tier"]) + 1
		if next_tier < td.tiers.size() and td.tiers[next_tier] - count == 1 and int(t["tier"]) < 0:
			return "The %s trait needed 1 more unit." % td.display_name
	if r.first_fall_tick >= 0 and not r.first_fall_back and r.first_fall_tick <= 5 * run.content.config.ticks_per_second:
		return "Your front row was too thin."
	if et != null:
		match et.id:
			&"casters":
				return "Their Casters' skills hit too hard."
			&"brutes":
				return "Their Brutes were too tough to bring down."
			&"raiders":
				return "Their Raiders hit hard and fast at the start."
			&"wild_animals":
				return "The animals were on you fast. Put your toughest units in front."
	if r.top_enemy_name != "" and r.top_enemy_pm > 0:
		return "Their %s did %d%% of their damage." % [r.top_enemy_name, (r.top_enemy_pm + 5) / 10]
	return "They were too strong this time."
