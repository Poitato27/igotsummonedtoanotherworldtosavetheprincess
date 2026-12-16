## Run saves (GDD §8 "Saves", §8b): a night is saved as its options + the input log (what each action
## did, with timestamps), between fights. Loading replays the log, so the shop, the waves and every
## fight come back exactly; a fight that was running when the game closed is played again from its
## seed with the board locked. Each log carries a data-version hash: a log made with other data is
## refused instead of replaying wrong.
class_name SaveSystem
extends RefCounted

const RUN_PATH: String = "user://run_save.json"
const PLAYTEST_DIR: String = "user://playtests"
const VERSION: int = 1


## A hash of everything that changes how a night plays (units, traits, numbers).
static func data_hash(cs: ContentSet) -> int:
	var parts := PackedStringArray()
	for u: UnitData in cs.units + cs.unlock_units:
		var traits := PackedStringArray()
		for t: TraitData in u.traits():
			traits.append(String(t.id))
		var ab: String = ""
		if u.ability != null:
			for e: EffectData in u.ability.effects:
				ab += "%d:%d:%d:%d:%d;" % [e.kind, e.value, e.duration_ticks, e.radius, e.stat]
		parts.append("%s|%d|%d|%s|%s" % [u.id, u.cost, u.role, ",".join(traits), ab])
	for t: TraitData in cs.traits:
		parts.append("%s|%s|%s|%s|%d" % [t.id, t.tiers, t.bonus_values, t.special_values, t.special])
	for u: UnitData in cs.enemy_templates + cs.elite_templates + cs.boss_templates:
		parts.append("%s|%d|%d|%d" % [u.id, u.cost, u.role, u.threat])
	for e: EnemyTypeData in cs.enemy_types:
		parts.append("%s|%d|%d|%d|%d|%d" % [e.id, e.health_pm, e.armor_bonus, e.attack_speed_pm, e.early_attack_pm, e.ability_taken_pm])
	var c: EconomyConfig = cs.config
	parts.append("%s|%s|%s|%s|%s|%d" % [c.base_health, c.base_attack, c.copies_by_cost, c.shop_odds, c.tonight_by_cost, c.tonight_traits])
	parts.append("%d|%d|%d|%d|%s|%d|%d|%s|%s" % [c.budget_base, c.budget_per_fight, c.budget_night_per_fight, c.budget_night_add, c.budget_pm_by_night, c.elite_budget_pm, c.boss_budget_pm, c.fights_per_night, c.base_start_level])
	parts.append("%d|%d|%d|%d|%d|%d|%d" % [c.boss_power_pm, c.boss_share_pm, c.bounty_budget_pm, c.gold_bounty_win, c.bounty_loss_damage, c.gold_boss, c.gold_final_retry])
	parts.append("%d|%d" % [c.crit_damage_pm, c.max_chance_pm])
	parts.append("%d|%d|%d|%d|%d|%d|%d|%d" % [c.start_gold, c.night_pay, c.gold_per_fight, c.gold_per_win, c.gold_night_survived, c.reroll_price, c.level_up_price, c.castle_health])
	var ints: Array[int] = []
	for p: String in parts:
		ints.append(p.hash())
	return DetHash.hash_ints(ints)


static func make_save(cs: ContentSet, state: NightState) -> Dictionary:
	return {"version": VERSION, "data_hash": str(data_hash(cs)), "options": state.start_options, "log": state.input_log}


## Rebuilds a night from a save. Returns null if the save is from other data or doesn't replay.
static func restore(cs: ContentSet, save: Dictionary) -> NightState:
	if int(save.get("version", 0)) != VERSION or str(save.get("data_hash", "")) != str(data_hash(cs)):
		return null
	var opts: NightOptions = NightOptions.from_dict(save.get("options", {}))
	var state := NightState.new(cs, opts)
	var entries: Array = save.get("log", [])
	# A trailing Ready means the game closed during that fight: replay up to it, and let the
	# screen play that fight again from its seed (the board is locked).
	var tail_ready: bool = not entries.is_empty() and str(entries[-1].get("a", "")) == "ready" and not (entries[-1] as Dictionary).has("h")
	var body: Array = entries.slice(0, entries.size() - 1) if tail_ready else entries
	if not state.replay(_ints(body)):
		return null
	if tail_ready:
		state.pending_fight = true
	return state


## JSON gives floats; the log uses whole numbers only.
static func _ints(entries: Array) -> Array:
	var out: Array = []
	for e: Variant in entries:
		var d: Dictionary = {}
		for k: Variant in (e as Dictionary):
			var v: Variant = e[k]
			d[k] = int(v) if v is float else v
		out.append(d)
	return out


static func write(path: String, data: Dictionary) -> bool:
	var dir: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	return true


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func clear_run() -> void:
	if FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(RUN_PATH)
