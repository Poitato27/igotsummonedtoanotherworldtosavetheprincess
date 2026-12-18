## The why line under a fight result (GDD section 5, "Fight result"): one plain sentence.
## On a loss it names something you can change; on a win it names the star.
class_name WhyLine
extends RefCounted


static func make(ns: NightState, r: FightResult) -> String:
	if r.won():
		return _win_line(ns, r)
	return _loss_line(ns, r)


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
		return "Their %s jumped your back line." % et.display_name
	if r.outcome == FightResult.Outcome.LOSS_TIME:
		return "Time ran out with %d enem%s still up. You needed more damage." % [r.enemies_alive, "y" if r.enemies_alive == 1 else "ies"]
	for t: Dictionary in ns.active_traits():
		var td: TraitData = t["trait"]
		var count: int = t["count"]
		var next_tier: int = int(t["tier"]) + 1
		if next_tier < td.tiers.size() and td.tiers[next_tier] - count == 1 and int(t["tier"]) < 0:
			return "The %s trait needed 1 more unit." % td.display_name
	if r.first_fall_tick >= 0 and not r.first_fall_back and r.first_fall_tick <= 5 * run.content.config.ticks_per_second:
		return "Your front line was too thin."
	if et != null:
		match et.id:
			&"casters":
				return "Their Casters' spells hit too hard."
			&"brutes":
				return "Their Brutes were too tough to bring down."
			&"raiders":
				return "Their Raiders hit hard and fast at the start."
			&"wild_animals":
				return "The animals were on you fast. Put your toughest units in front."
	if r.top_enemy_name != "" and r.top_enemy_pm > 0:
		return "Their %s did %d%% of their damage." % [r.top_enemy_name, (r.top_enemy_pm + 5) / 10]
	return "They were too strong this time."
