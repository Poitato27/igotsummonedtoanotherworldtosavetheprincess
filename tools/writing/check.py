"""Checks the game's writing in writing/ against the GDD rules. Prints only problems.

  python tools/writing/check.py            # errors fail (exit 1), word-count drift is a warning
  python tools/writing/check.py --strict   # warnings fail too

What it checks (GDD v1.5 §4, §7, §8 data checks and string-table lint):
- roster.csv: 28 units, 8 romance options, ages 21+, unit counts by cost (all, run 1, unlocks), the run-1 trait rule
  (each of the 6 starter traits on 4+ run-1 units, 2+ of them costing 1-2) and Rogue/Elven on 4+ unlocks.
- chats.csv: every normal unit has step1+step2; every romance option has heart1-5 (#6-#8 also step1+step2);
  word counts (steps about 40, hearts about 60, +-20% is a warning); replies <= 12 words, answers <= 20;
  every heart has an [ADULT SCENE: <name>, heart <N>, ...] placeholder.
- quiet_word.csv: each romance option has one worry per Night Effect that never nerfs one of her traits (5 each).
- tools/voice/lines.csv: every voiced line <= 12 words (GDD: a partner line over 12 words fails the build).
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
NIGHT_EFFECT_NERFS = {  # GDD §4: Night Effect -> the trait it nerfs
    "fog": "Knight", "blood_moon": "Cleric", "holy_night": "Rogue", "iron_rain": "Order of the Flame",
    "the_king_rides_out": "Elven", "elven_moon": "Mage", "storm": "Archer", "hunters_moon": "Royal Guard",
}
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
            if not re.fullmatch(rf"\[ADULT SCENE: {first}, heart {n_heart}, [^\]]+\]", r["scene_adult"]):
                errors.append(f"chats.csv {k}: scene_adult must be [ADULT SCENE: {first}, heart {n_heart}, ...]")
            if not r["scene_sfw"]:
                errors.append(f"chats.csv {k}: empty scene_sfw")
        elif r["scene_sfw"] or r["scene_adult"]:
            errors.append(f"chats.csv {k}: step chats have no scene")
        for c in ("text", "reply_a", "answer_a", "reply_b", "answer_b", "scene_sfw"):
            scan(f"chats.csv {k}.{c}", r[c])


def check_quiet_word(units: dict[str, dict[str, str]]) -> None:
    rows = load(W / "quiet_word.csv")
    have = Counter((r["unit"], r["night_effect"]) for r in rows)
    for u in units.values():
        if u["kind"] != "romance":
            continue
        mine = {u["origin"], *u["classes"].split(";")}
        legal = [ne for ne, nerf in NIGHT_EFFECT_NERFS.items() if nerf not in mine]
        for ne in legal:
            if have[(u["id"], ne)] != 1:
                errors.append(f"quiet_word.csv: {u['id']} needs exactly one worry for {ne}")
        for (uid, ne) in have:
            if uid == u["id"] and ne not in legal:
                errors.append(f"quiet_word.csv: {uid} has a worry for {ne}, which nerfs one of her traits")
    for r in rows:
        k = r["key"]
        if not 20 <= words(r["worry"]) <= 48:
            warnings.append(f"quiet_word.csv {k}: worry is {words(r['worry'])} words (about 30-40)")
        for c, mx in (("reply_a", 12), ("reply_b", 12), ("answer_a", 20), ("answer_b", 20)):
            if not r[c] or words(r[c]) > mx:
                errors.append(f"quiet_word.csv {k}.{c}: empty or over {mx} words")
        for c in ("worry", "reply_a", "answer_a", "reply_b", "answer_b"):
            scan(f"quiet_word.csv {k}.{c}", r[c])


def check_voice() -> None:
    for r in load(LINES):
        where = f"lines.csv {r['speaker']}/{r['key']}"
        if words(r["text"]) > 12:
            errors.append(f"{where}: {words(r['text'])} words (max 12)")
        if re.search(r"\d", r["text"]):
            warnings.append(f"{where}: spell numbers as words for the voice")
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
