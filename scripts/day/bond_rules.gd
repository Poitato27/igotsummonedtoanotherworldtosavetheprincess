## Bond bars (GDD §7). Normal units: 20 points, steps at 10 and 20. Romance options: 100 points,
## hearts every 20. Romance options #6-#8 are normal units until M6b: steps at 10 and 20, then they keep
## saving up to 100 (no hearts shown yet). Max 40 bond per unit per run, from all sources.
class_name BondRules
extends RefCounted


static func bar_size(cfg: DayConfig, u: UnitData) -> int:
	return cfg.romance_bar if u.is_romance() else cfg.normal_bar


## Hearts for romance options #1-#5; steps for everyone else.
static func uses_hearts(cfg: DayConfig, u: UnitData) -> bool:
	return u.is_romance() and u.romance_no < cfg.late_romance_from


## How many steps (or hearts) these points fill.
static func stage(cfg: DayConfig, u: UnitData, points: int) -> int:
	if uses_hearts(cfg, u):
		return mini(points, cfg.romance_bar) / cfg.romance_heart
	return mini(points, cfg.normal_bar) / cfg.normal_step


## "Bar full": 20/20, or 100/100 for a romance option (#6-#8 too).
static func bar_full(cfg: DayConfig, u: UnitData, points: int) -> bool:
	return points >= bar_size(cfg, u)


## Bar text, one format everywhere (GDD §9a): "Heart 2 · 45 / 100" for heroines, "12 / 20" for the others
## (#6-#8 before their hearts: "34 / 100", no placeholder text).
static func bar_text(cfg: DayConfig, u: UnitData, points: int) -> String:
	var size: int = bar_size(cfg, u)
	var t: String = "%d / %d" % [mini(points, size), size]
	if uses_hearts(cfg, u):
		t = "Heart %d · %s" % [stage(cfg, u, points), t]
	return t


## "+14 this run (max 40)" where the run matters (Units tab, run end).
static func run_text(cfg: DayConfig, this_run: int) -> String:
	return "+%d this run (max %d)" % [mini(this_run, cfg.bond_cap_per_run), cfg.bond_cap_per_run]


## Steps or hearts open: like stage(), but Heart 3 and up wait for the Heart 3 challenge, and Heart 5
## waits for one of the 3 Heart 5 paths (GDD §7).
static func open_stage(cfg: DayConfig, u: UnitData, points: int, heart3_done: bool, heart5_done: bool = true) -> int:
	var st: int = stage(cfg, u, points)
	if uses_hearts(cfg, u) and st >= 3 and not heart3_done:
		return 2
	if uses_hearts(cfg, u) and st >= 5 and not heart5_done:
		return 4
	return st
