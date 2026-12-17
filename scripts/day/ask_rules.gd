## Her ask (GDD §7, from run 3): each night your partner asks one thing. Done = +5 bond (inside the 40 cap),
## a ♥ on the fight result. Max 4 a run, never the same twice. Checked from the night's fight results.
## The 5 shared templates plus her signature ask (template 6: rolls at most once a run, on night 3 or 4,
## counts toward the max 4). Her own words for each come from writing/asks.csv.
class_name AskRules
extends RefCounted

enum Ask { NONE, ROW, TRAIT_MATES, SHE_STANDS, BIG_FIGHT, CLEAN_HALF, SIGNATURE }

const ALL: Array[int] = [Ask.ROW, Ask.TRAIT_MATES, Ask.SHE_STANDS, Ask.BIG_FIGHT, Ask.CLEAN_HALF]
const MAX_A_RUN: int = 4
const BOND: int = 5
const SIGNATURE_FROM_NIGHT: int = 3
## Wren's signature: win in this many seconds of fight time or less (asks.csv, a sweep number).
const FAST_WIN_SECONDS: int = 18


## Her row in writing/asks.csv for this template ({} if not written).
static func row(ask: int, p: UnitData) -> Dictionary:
	if p == null:
		return {}
	for r: Dictionary in WritingTable.rows("asks.csv"):
		if str(r.get("unit", "")) == String(p.id) and int(r.get("template", 0)) == ask:
			return r
	return {}


## Her words when it is done ("Front row, side by side. That is how it is done."), or "".
static func done_line(ask: int, p: UnitData) -> String:
	return str(row(ask, p).get("done", ""))


## Her row for template 1: melee partners ask for the front row, ranged ones for the back row.
static func wants_front(p: UnitData) -> bool:
	return not p.is_ranged()


## "win a fight with me in the front row" (shown as "♥ Isolde asks: …").
static func text(ask: int, p: UnitData) -> String:
	var own: String = str(row(ask, p).get("text", ""))
	if own != "":
		return own
	match ask:
		Ask.ROW:
			return "win a fight with me in the %s row" % ("front" if wants_front(p) else "back")
		Ask.TRAIT_MATES:
			var t: String = p.heart3_trait.display_name if p != null and p.heart3_trait != null else "my trait"
			return "win a fight with me and 2 other %s units" % t
		Ask.SHE_STANDS:
			return "win a fight with me still standing"
		Ask.BIG_FIGHT:
			return "win tonight's big fight with me still standing"
		Ask.CLEAN_HALF:
			return "lose no fight before Midnight"
	return ""


## Tonight's ask: a random template not used this run that tonight can make possible. NONE after 4.
static func roll(run_seed: int, night: int, used: Array[int], p: UnitData, company: Array[UnitData]) -> int:
	if p == null or used.size() >= MAX_A_RUN:
		return Ask.NONE
	var legal: Array[int] = []
	for a: int in ALL:
		if used.has(a):
			continue
		if a == Ask.TRAIT_MATES and not _mates_possible(p, company):
			continue
		legal.append(a)
	if night >= SIGNATURE_FROM_NIGHT and not used.has(Ask.SIGNATURE) and not row(Ask.SIGNATURE, p).is_empty():
		legal.append(Ask.SIGNATURE)
	if legal.is_empty():
		return Ask.NONE
	var rng: Pcg32 = RngStreams.make(run_seed, RngStreams.Stream.ASKS, night, 0)
	return legal[rng.bounded(legal.size())]


static func _mates_possible(p: UnitData, company: Array[UnitData]) -> bool:
	if p.heart3_trait == null:
		return false
	var n: int = 0
	for u: UnitData in company:
		if u.id != p.id and u.has_trait(p.heart3_trait.id):
			n += 1
	return n >= 2


## Did fight `i` (0-based, just finished) complete the ask? Reads the fight's board (ids, "*" = partner),
## the partner's row at fight start and the results so far.
static func check(ask: int, ns: NightState, i: int) -> bool:
	if i >= ns.results.size():
		return false
	var r: FightResult = ns.results[i]
	match ask:
		Ask.ROW:
			var p: UnitData = ns.partner
			var row: int = ns.fight_partner_rows[i] if i < ns.fight_partner_rows.size() else -1
			if p == null or row < 0 or not r.won():
				return false
			return row == (Hex.PLAYER_FIRST_ROW if wants_front(p) else Hex.BACK_ROW)
		Ask.TRAIT_MATES:
			var p2: UnitData = ns.partner
			if p2 == null or p2.heart3_trait == null or not r.won() or i >= ns.fight_boards.size():
				return false
			var her: bool = false
			var mates: Dictionary[String, bool] = {}
			for raw: String in ns.fight_boards[i]:
				if raw.begins_with("*"):
					her = true
					continue
				var u: UnitData = ns.content.unit_by_id(StringName(raw))
				if u != null and u.has_trait(p2.heart3_trait.id):
					mates[raw] = true
			return her and mates.size() >= 2
		Ask.SHE_STANDS:
			return r.won() and r.partner_alive
		Ask.BIG_FIGHT:
			return i == ns.fights - 1 and r.won() and r.partner_alive
		Ask.SIGNATURE:
			return r.won() and signature_done(ns.partner, r, ns.content.config.ticks_per_second)
		Ask.CLEAN_HALF:
			if i != ns.midnight_after() - 1:
				return false
			for k: int in i + 1:
				if not ns.results[k].won():
					return false
			return true
	return false


## Her signature ask's check on a won fight (writing/asks.csv `check`).
static func signature_done(p: UnitData, r: FightResult, tps: int) -> bool:
	if p == null:
		return false
	match String(p.id):
		"knight_commander":
			return not r.back_row_hit
		"court_mage":
			return r.partner_casts >= 2
		"merc_captain":
			return r.partner_last_kill
		"royal_physician":
			return r.units_lost == 0
		"flame_spellblade":
			return r.partner_kills >= 3
		"gate_warden":
			return r.partner_alive and not r.partner_took_damage
		"wildfire_scout":
			return r.ticks <= FAST_WIN_SECONDS * tps
		"winter_duchess":
			return r.partner_hp_pm > 500
	return false
