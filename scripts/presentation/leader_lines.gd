## Lord Malgrave's voiced lines (GDD §7): one before each boss fight, and a taunt about a romance option
## whose Heart 3 opened this run, before the next boss. Text from writing/voiced_lines.csv
## (speaker ENEMY_LEADER); audio from audio/vo/enemy_leader/ once baked.
class_name LeaderLines
extends RefCounted

const SPEAKER: String = "ENEMY_LEADER"
const BOSS_KEYS: Dictionary = {
	&"brannoc_the_ram": "boss_ram",
	&"vex_the_night_hunter": "boss_hunter",
	&"lord_malgrave": "boss_final",
}


static func boss_key(boss: UnitData) -> String:
	return str(BOSS_KEYS.get(boss.id, "")) if boss != null else ""


static func taunt_key(romance_id: StringName) -> String:
	return "heart3_" + String(romance_id).to_upper() if romance_id != &"" else ""


static func text(key: String) -> String:
	if key == "":
		return ""
	for r: Dictionary in WritingTable.rows("voiced_lines.csv"):
		if r.get("speaker", "") == SPEAKER and r.get("key", "") == key:
			return str(r.get("text", ""))
	return ""
