"""Checks the game's writing in writing/ against the GDD rules. Prints only problems.

  python tools/writing/check.py            # errors fail (exit 1), word-count drift is a warning
  python tools/writing/check.py --strict   # warnings fail too

What it checks (GDD v1.9 §4, §7, §8 data checks and string-table lint; roster counts still follow the v1.5 table
until game step G1 switches the 8 cut units off in data):
- roster.csv: 28 units, 8 romance options, ages 21+, unit counts by cost (all, run 1, unlocks), the run-1 trait rule
  (each of the 6 starter traits on 4+ run-1 units, 2+ of them costing 1-2) and Rogue/Elven on 4+ unlocks.
- chats.csv: every normal unit has step1+step2; every romance option has heart1-5 (#6-#8 also step1+step2);
  word counts (steps about 40, hearts about 60, +-20% is a warning); replies <= 12 words, answers <= 20;
  every heart has an [ADULT SCENE: <name>, heart <N>, ...] placeholder.
- quiet_word.csv: each romance option has 5 worries on 5 different starter traits, one marked main (first row).
- partner_lines, asks, advice, heart4_worry, heart_lines, welcome: full set per romance option, word limits.
- tools/voice/lines.csv: exactly the 24 voiced keys per romance option, every line 1-12 words, reacting dawn and
  run-end lines neutral in tone.
- Card limits: event, Midnight Bonus and relic cards <= 120 characters, Night Effect flavor <= 60.
- Every file: banned player-facing words (capped, buff limit, threat, planned level, tier, trait count) and
  content-rule words (girl, boy, child, teen, slave, captive, prisoner, step-sister, ...), whole words only.
"""
from __future__ import annotations

import argparse
import csv
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
W = ROOT / "writing"
LINES = ROOT / "tools" / "voice" / "lines.csv"

BANNED = ["capped", "buff limit", "threat", "planned level", "tier", "tiers", "trait count"]
CONTENT = ["girl", "girls", "boy", "boys", "child", "childlike", "kid", "kids", "teen", "teenage", "teenager",
           "underage", "schoolgirl", "loli", "petite", "slave", "slaves", "captive", "captives", "prisoner",
           "prisoners", "spoils", "stepsister", "step-sister", "stepmother", "step-mother", "stepbrother",
           "step-brother", "incest", "drunk", "hypnotized", "enthralled"]
NIGHT_EFFECT_TRAIT = {  # GDD v1.9 §4: every Night Effect is "+1 [trait] tonight"
    "iron_rain": "Knight", "hunters_moon": "Archer", "storm": "Mage", "holy_night": "Cleric",
    "the_king_rides_out": "Royal Guard", "blood_moon": "Order of the Flame", "elven_moon": "Elven", "fog": "Rogue",
}
ASKS = ["row", "trait", "standing", "big_fight", "clean_midnight", "signature"]
ADVICE = ["no_front_tank", "backline_first", "level_up", "trait_one_short", "two_copies", "gold_unspent",
          "bench_trait", "buffed_empty", "enemy_raiders", "enemy_engineers", "enemy_ambushers", "enemy_shieldwall"]
VOICED = [f"dawn_{s}_{i}" for s in "abc" for i in (1, 2, 3)] + [
    "dawn_breached", "dawn_ask_done", "dawn_heavy_loss", "dawn_clean", "run_won_strong", "run_won_damaged",
    "run_won_breached", "run_lost_early", "run_lost_n3", "run_lost_n4"] + [f"heart_{i}" for i in range(1, 6)]
STARTER_TRAITS = ["Knight", "Archer", "Mage", "Cleric", "Royal Guard", "Order of the Flame"]
COUNTS = {"all": [8, 7, 6, 4, 3], "run1": [5, 4, 4, 3, 2]}  # GDD §4 unit counts by cost 1-5

errors: list[str] = []
warnings: list[str] = []


def load(path: Path) -> list[dict[str, str]]:
    with open(path, newline="", encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def words(s: str) -> int:
    return len(s.split())


def scan(where: str, text: str) -> None:
    low = text.lower()
    for w in BANNED + CONTENT:
        if re.search(r"(?<![\w-])" + re.escape(w) + r"(?![\w-])", low):
            errors.append(f"{where}: banned word '{w}'")


def check_roster() -> dict[str, dict[str, str]]:
    rows = load(W / "roster.csv")
    units = {r["id"]: r for r in rows}
    if len(units) != 28:
        errors.append(f"roster.csv: {len(units)} units, want 28")
    romance = [r for r in rows if r["kind"] == "romance"]
    if len(romance) != 8:
        errors.append(f"roster.csv: {len(romance)} romance options, want 8")
    for r in rows:
        if int(r["age"]) < 21:
            errors.append(f"roster.csv {r['id']}: age {r['age']} (all characters are 21+)")
        n = len(r["classes"].split(";"))
        if not (1 <= n <= 2) or (r["kind"] == "romance" and n != 2):
            errors.append(f"roster.csv {r['id']}: {n} classes")
        if r["kind"] == "romance" and len(r["pitch"].split()) > 12:
            errors.append(f"roster.csv {r['id']}: pitch over 12 words")
        for c in ("bio", "personality", "pitch"):
            scan(f"roster.csv {r['id']}.{c}", r[c])
    by_cost = lambda rs: [sum(1 for r in rs if int(r["cost"]) == c) for c in range(1, 6)]  # noqa: E731
    run1 = [r for r in rows if r["availability"] == "run1"]
    if by_cost(rows) != COUNTS["all"]:
        errors.append(f"roster.csv: units by cost {by_cost(rows)}, want {COUNTS['all']}")
    if by_cost(run1) != COUNTS["run1"]:
        errors.append(f"roster.csv: run-1 units by cost {by_cost(run1)}, want {COUNTS['run1']}")
    free = [r for r in rows if r["availability"] == "free_after_run1"]
    if sorted(int(r["cost"]) for r in free) != [1, 2]:
        errors.append("roster.csv: want exactly one 1-cost and one 2-cost free_after_run1 unit")
    if any(r["availability"] != "run1" for r in romance):
        errors.append("roster.csv: all romance options must be run-1 units")

    def traits(r: dict[str, str]) -> list[str]:
        return [r["origin"]] + r["classes"].split(";")

    for t in STARTER_TRAITS:
        have = [r for r in run1 if t in traits(r)]
        cheap = [r for r in have if int(r["cost"]) <= 2]
        if len(have) < 4 or len(cheap) < 2:
            errors.append(f"roster.csv: starter trait {t} on {len(have)} run-1 units ({len(cheap)} cost 1-2), "
                          "want 4+ (2+)")
    for t in ("Rogue", "Elven"):
        have = [r for r in rows if r["availability"] != "run1" and t in traits(r)]
        cheap = [r for r in have if int(r["cost"]) <= 2]
        if len(have) < 4 or len(cheap) < 2:
            errors.append(f"roster.csv: {t} on {len(have)} unlocks ({len(cheap)} cost 1-2), want 4+ (2+)")
        if any(t in traits(r) for r in run1):
            warnings.append(f"roster.csv: {t} is on a run-1 unit but is not a run-1 trait")
    h3 = Counter(r["heart3_trait"] for r in romance)
    for t in STARTER_TRAITS:
        if not 1 <= h3[t] <= 2:
            errors.append(f"roster.csv: {t} is the Heart 3 trait of {h3[t]} options, want 1-2")
    return units


def check_chats(units: dict[str, dict[str, str]]) -> None:
    rows = load(W / "chats.csv")
    keys = Counter(r["key"] for r in rows)
    for k, n in keys.items():
        if n > 1:
            errors.append(f"chats.csv: {k} appears {n} times")
    for u in units.values():
        need = []
        if u["kind"] == "normal" or int(u["romance_no"] or 0) >= 6:
            need += ["step1", "step2"]
        if u["kind"] == "romance":
            need += [f"heart{i}" for i in range(1, 6)]
        for s in need:
            if f"chat_{u['id']}_{s}" not in keys:
                errors.append(f"chats.csv: missing chat_{u['id']}_{s}")
    for r in rows:
        k = r["key"]
        if r["unit"] not in units:
            errors.append(f"chats.csv {k}: unknown unit {r['unit']}")
            continue
        heart = r["stage"].startswith("heart")
        target = 60 if heart else 40
        n = words(r["text"])
        if not 0.8 * target <= n <= 1.2 * target:
            warnings.append(f"chats.csv {k}: {n} words (about {target})")
        for c in ("reply_a", "reply_b"):
            if not r[c] or words(r[c]) > 12:
                errors.append(f"chats.csv {k}.{c}: empty or over 12 words")
        for c in ("answer_a", "answer_b"):
            if not r[c] or words(r[c]) > 20:
                errors.append(f"chats.csv {k}.{c}: empty or over 20 words")
        if heart:
            first = units[r["unit"]]["name"].split()[0]
            n_heart = r["stage"][-1]
            if n_heart in "12" and r["scene_adult"]:
                errors.append(f"chats.csv {k}: hearts 1-2 are SFW only (GDD v1.9 §7), no [ADULT SCENE]")
            if n_heart in "345" and not re.fullmatch(rf"\[ADULT SCENE: {first}, heart {n_heart}, [^\]]+\]", r["scene_adult"]):
                errors.append(f"chats.csv {k}: scene_adult must be [ADULT SCENE: {first}, heart {n_heart}, ...]")
            if not r["scene_sfw"]:
                errors.append(f"chats.csv {k}: empty scene_sfw")
        elif r["scene_sfw"] or r["scene_adult"]:
            errors.append(f"chats.csv {k}: step chats have no scene")
        for c in ("text", "reply_a", "answer_a", "reply_b", "answer_b", "scene_sfw"):
            scan(f"chats.csv {k}.{c}", r[c])


def check_quiet_word(units: dict[str, dict[str, str]]) -> None:
    """GDD v1.9 §4: each partner has 5 worries, each tied to a different starter trait (by its Night Effect).
    The row marked main is her first worry in data (Heart 4 uses it when no worry was heard)."""
    rows = load(W / "quiet_word.csv")
    for u in units.values():
        if u["kind"] != "romance":
            continue
        mine = [r for r in rows if r["unit"] == u["id"]]
        traits = [r["trait"] for r in mine]
        if len(mine) != 5 or len(set(traits)) != 5:
            errors.append(f"quiet_word.csv: {u['id']} needs 5 worries on 5 different traits, has {traits}")
        for r in mine:
            if r["trait"] not in STARTER_TRAITS or NIGHT_EFFECT_TRAIT.get(r["night_effect"]) != r["trait"]:
                errors.append(f"quiet_word.csv {r['key']}: {r['night_effect']} does not buff {r['trait']}")
        mains = [r for r in mine if r["main"] == "yes"]
        if len(mains) != 1 or (mine and mine[0]["main"] != "yes"):
            errors.append(f"quiet_word.csv: {u['id']} needs exactly 1 main worry, as her first row")
    for r in rows:
        k = r["key"]
        if not 20 <= words(r["worry"]) <= 55:
            warnings.append(f"quiet_word.csv {k}: worry is {words(r['worry'])} words (about 30-50)")
        for c, mx in (("reply_a", 12), ("reply_b", 12), ("answer_a", 20), ("answer_b", 20)):
            if not r[c] or words(r[c]) > mx:
                errors.append(f"quiet_word.csv {k}.{c}: empty or over {mx} words")
        for c in ("worry", "reply_a", "answer_a", "reply_b", "answer_b"):
            scan(f"quiet_word.csv {k}.{c}", r[c])


def check_scenes(units: dict[str, dict[str, str]]) -> None:
    """GDD v1.9 §7 heart scenes: Hearts 1-2 about 250 words, SFW only; Hearts 3-5 about 450 with the SFW setup
    and the [ADULT SCENE] placeholder (same as chats.csv). Heart 4 holds {worry_passage}, Heart 5 holds {recall}."""
    rows = load(W / "scenes.csv")
    chats = {r["key"]: r for r in load(W / "chats.csv")}
    have = {(r["unit"], r["heart"]) for r in rows}
    for uid in romance_ids(units):
        for h in "12345":
            if (uid, h) not in have:
                errors.append(f"scenes.csv: missing scene_{uid}_heart{h}")
    for r in rows:
        k, h, t = r["key"], r["heart"], r["text"]
        n = words(t)
        lo, hi = (200, 310) if h in "12" else (340, 540)
        if not lo <= n <= hi:
            warnings.append(f"scenes.csv {k}: {n} words (about {250 if h in '12' else 450})")
        ad = chats.get(f"chat_{r['unit']}_heart{h}", {}).get("scene_adult", "")
        if h in "12" and ("[ADULT SCENE" in t or r["scene_adult"]):
            errors.append(f"scenes.csv {k}: hearts 1-2 are SFW only")
        if h in "345" and (not r["scene_adult"] or r["scene_adult"] not in t or r["scene_adult"] != ad):
            errors.append(f"scenes.csv {k}: needs its [ADULT SCENE] placeholder in the text, same as chats.csv")
        if h == "4" and "{worry_passage}" not in t:
            errors.append(f"scenes.csv {k}: Heart 4 needs {{worry_passage}}")
        if h == "5" and "{recall}" not in t:
            errors.append(f"scenes.csv {k}: Heart 5 needs {{recall}}")
        scan(f"scenes.csv {k}", t)


def romance_ids(units: dict[str, dict[str, str]]) -> list[str]:
    return [u["id"] for u in units.values() if u["kind"] == "romance"]


def check_partner_text(units: dict[str, dict[str, str]]) -> None:
    """GDD v1.9 §7 Lines and Her ask: the text-only partner lines, asks, advice, Heart 4 and Heart 5 sentences,
    Heart 4 worry passages and the run-1 welcome chat."""
    pl = load(W / "partner_lines.csv")
    asks = load(W / "asks.csv")
    adv = load(W / "advice.csv")
    h4w = load(W / "heart4_worry.csv")
    hl = load(W / "heart_lines.csv")
    wel = load(W / "welcome.csv")
    qw = load(W / "quiet_word.csv")
    for uid in romance_ids(units):
        n = Counter((r["kind"], r["set"]) for r in pl if r["unit"] == uid)
        want = {("fight_lost", ""): 1, **{("night_end", s): 2 for s in "abc"}, **{("hang_out", s): 6 for s in "abc"}}
        if dict(n) != want:
            errors.append(f"partner_lines.csv: {uid} has {dict(n)}, want 2 end-of-night and 6 Hang Out per set + 1 fight_lost")
        mine = {r["ask"]: r for r in asks if r["unit"] == uid}
        if sorted(mine) != sorted(ASKS):
            errors.append(f"asks.csv: {uid} needs the 5 templates + 1 signature, has {sorted(mine)}")
        if "signature" in mine and not mine["signature"]["check"]:
            errors.append(f"asks.csv: {uid} signature ask has no fight-log check")
        a = [r["check"] for r in adv if r["unit"] == uid]
        if sorted(a) != sorted(ADVICE):
            errors.append(f"advice.csv: {uid} needs one line per check {ADVICE}")
        worries = {r["night_effect"] for r in qw if r["unit"] == uid}
        passages = {r["night_effect"] for r in h4w if r["unit"] == uid}
        if worries != passages:
            errors.append(f"heart4_worry.csv: {uid} passages {sorted(passages)} do not match her worries {sorted(worries)}")
        kinds = {r["kind"]: r["text"] for r in hl if r["unit"] == uid}
        if sorted(kinds) != ["h4_ask", "h4_general", "h5_recall_a", "h5_recall_b"]:
            errors.append(f"heart_lines.csv: {uid} needs h4_ask, h4_general, h5_recall_a, h5_recall_b")
        elif "{ask}" not in kinds["h4_ask"]:
            errors.append(f"heart_lines.csv: {uid} h4_ask has no {{ask}}")
        else:
            for r in mine.values():
                if words(kinds["h4_ask"].replace("{ask}", r["short"])) > 25:
                    warnings.append(f"heart_lines.csv: {uid} h4_ask with '{r['short']}' is over 25 words")
        if sum(1 for r in wel if r["unit"] == uid) != 1:
            errors.append(f"welcome.csv: {uid} needs exactly 1 welcome chat")
    for r in pl:
        if words(r["text"]) > 12:
            errors.append(f"partner_lines.csv {r['key']}: {words(r['text'])} words (max 12)")
        scan(f"partner_lines.csv {r['key']}", r["text"])
    for r in asks:
        if words(r["done"]) > 12:
            errors.append(f"asks.csv {r['key']}.done: {words(r['done'])} words (max 12)")
        if words(r["text"]) > 10:
            errors.append(f"asks.csv {r['key']}.text: over 10 words (it sits under her trait banner)")
        for c in ("text", "short", "done"):
            scan(f"asks.csv {r['key']}.{c}", r[c])
    for r in adv:
        if words(r["text"]) > 12:
            errors.append(f"advice.csv {r['key']}: {words(r['text'])} words (max 12)")
        for ph in re.findall(r"\{(\w+)\}", r["text"]):
            if ph not in ("trait", "unit"):
                errors.append(f"advice.csv {r['key']}: unknown placeholder {{{ph}}}")
        scan(f"advice.csv {r['key']}", r["text"])
    for r in h4w:
        if not 45 <= words(r["text"]) <= 80:
            warnings.append(f"heart4_worry.csv {r['key']}: {words(r['text'])} words (about 60)")
        scan(f"heart4_worry.csv {r['key']}", r["text"])
    for r in hl:
        scan(f"heart_lines.csv {r['key']}", r["text"])
    for r in wel:
        if not 45 <= words(r["text"]) <= 75:
            warnings.append(f"welcome.csv {r['key']}: {words(r['text'])} words (about 60)")
        for c, mx in (("reply_a", 12), ("reply_b", 12), ("answer_a", 20), ("answer_b", 20)):
            if not r[c] or words(r[c]) > mx:
                errors.append(f"welcome.csv {r['key']}.{c}: empty or over {mx} words")
        for c in ("text", "reply_a", "answer_a", "reply_b", "answer_b"):
            scan(f"welcome.csv {r['key']}.{c}", r[c])


def check_voice() -> None:
    rows = load(LINES)
    for sp in sorted({r["speaker"] for r in rows} - {"ENEMY_LEADER"}):
        keys = [r["key"] for r in rows if r["speaker"] == sp]
        if keys != VOICED:
            errors.append(f"lines.csv {sp}: want exactly the 24 voiced keys of GDD v1.9 §7 in order")
    for r in rows:
        where = f"lines.csv {r['speaker']}/{r['key']}"
        if not r["text"] or words(r["text"]) > 12:
            errors.append(f"{where}: {words(r['text'])} words (1-12)")
        if re.search(r"\d", r["text"]):
            warnings.append(f"{where}: spell numbers as words for the voice")
        neutral = r["key"].startswith(("run_", "dawn_breached", "dawn_ask", "dawn_heavy", "dawn_clean"))
        if neutral and re.search(r"\b(love|my heart|dear|kiss)\b", r["text"].lower()):
            errors.append(f"{where}: reacting dawn and run-end lines are neutral in tone (fit every heart)")
        scan(where, r["text"])


def check_cards() -> None:
    limits = {"events.csv": {"text": 120}, "midnight_bonuses.csv": {"card_text": 120},
              "relics.csv": {"card_text": 120}, "night_effects.csv": {"flavor": 60},
              "old_friends.csv": {"card_text": 120}, "hang_out_pool.csv": {}, "glossary.csv": {},
              "tips.csv": {}, "new_this_run.csv": {}, "enemies.csv": {"blurb": 100}, "story.csv": {}}
    for name, lim in limits.items():
        for i, r in enumerate(load(W / name), 2):
            for c, v in r.items():
                if c in lim and len(v) > lim[c]:
                    errors.append(f"{name} line {i}: {c} is {len(v)} characters (max {lim[c]})")
                scan(f"{name} line {i}.{c}", v or "")
    for r in load(W / "hang_out_pool.csv"):
        if words(r["text"]) > 12:
            errors.append(f"hang_out_pool.csv {r['class']} {r['n']}: over 12 words")
    for r in load(W / "new_this_run.csv"):
        if words(r["text"]) > 12:
            errors.append(f"new_this_run.csv run {r['run']} {r['thing']}: over 12 words")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true", help="warnings fail too")
    o = ap.parse_args()
    units = check_roster()
    check_chats(units)
    check_quiet_word(units)
    check_partner_text(units)
    check_scenes(units)
    check_voice()
    check_cards()
    for e in errors:
        print("ERROR", e)
    for w in warnings:
        print("warn ", w)
    print(f"{len(errors)} errors, {len(warnings)} warnings")
    return 1 if errors or (o.strict and warnings) else 0


if __name__ == "__main__":
    sys.exit(main())
