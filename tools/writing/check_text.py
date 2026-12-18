"""Check the game text files in game/data/text/ against docs/WRITING_STYLE.md.

Run: python tools/writing/check_text.py
Fails (exit 1) on missing keys, broken placeholders, banned phrases, hard words or runs of tiny sentences.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEXT = ROOT / "game" / "data" / "text"
HEROINES = ["isolde", "maren", "greta", "elodie", "sera", "wren", "kes", "astrid"]
NEEDS_OK = {"shield_wall", "drill", "feast", "holy_water", "repair"}
TIP_MAX_CHARS = 190  # the advisor bubble fits about 190 characters at 17 px
EVENING_LINE_MAX_CHARS = 170
BANNED = ["i noticed", "slow and unhurried", "thee", "thou", "hath", "let us begin", "insufficient",
          "proceed", "synergy", "garrison"]
# Words above B2 that have slipped into game text before. Add to this list when a review finds one.
HARD_WORDS = ["lopsided", "muffled", "bookkeeping", "insufferable", "reckless", "crumble", "scramble",
              "scrambling", "sturdiest", "sturdy", "beleaguered", "henceforth", "perchance"]
NO_PRONOUNS = re.compile(r"\b(he|she|him|her|his|hers|himself|herself)\b", re.I)

errors = []


def check_style(where: str, text: str) -> None:
    low = text.lower()
    for b in BANNED:
        if re.search(r"\b" + re.escape(b) + r"\b", low):
            errors.append(f"{where}: banned phrase '{b}'")
    for w in HARD_WORDS:
        if re.search(r"\b" + w + r"\b", low):
            errors.append(f"{where}: hard word '{w}'")
    if "  " in text or text != text.strip():
        errors.append(f"{where}: extra spaces")
    # Never three tiny sentences (3 words or less) in a row.
    sentences = [s for s in re.split(r"(?<=[.!?])\s+", text) if s]
    run = 0
    for s in sentences:
        run = run + 1 if len(s.split()) <= 3 else 0
        if run >= 3:
            errors.append(f"{where}: three tiny sentences in a row")
            break


def check_tips() -> int:
    data = json.loads((TEXT / "advisor_tips.json").read_text(encoding="utf-8"))
    keys = [k["key"] for k in data["keys"]]
    if len(set(keys)) != len(keys):
        errors.append("advisor_tips: a key is listed twice")
    for k in data["keys"]:
        if k["group"] not in ("must", "pool"):
            errors.append(f"advisor_tips: key {k['key']} has group {k['group']}")
    if set(data["needs"]) != NEEDS_OK:
        errors.append("advisor_tips: 'needs' list changed; update NEEDS_OK and the README")
    count = 0
    for h in HEROINES:
        tips = data["tips"].get(h)
        if tips is None:
            errors.append(f"advisor_tips: no tips for {h}")
            continue
        if set(tips) != set(keys):
            errors.append(f"advisor_tips/{h}: keys differ: {sorted(set(tips) ^ set(keys))}")
        lords = 0
        for key, texts in tips.items():
            if not any("needs" not in t for t in texts):
                errors.append(f"advisor_tips/{h}/{key}: every text has 'needs'")
            for t in texts:
                count += 1
                where = f"advisor_tips/{h}/{key}"
                txt = t["text"]
                if t.get("needs") and t["needs"] not in NEEDS_OK:
                    errors.append(f"{where}: unknown needs '{t['needs']}'")
                if len(txt) > TIP_MAX_CHARS:
                    errors.append(f"{where}: {len(txt)} characters (max {TIP_MAX_CHARS})")
                if "{" in txt or "\n" in txt:
                    errors.append(f"{where}: tips have no placeholders or line breaks")
                lords += txt.lower().count("my lord")
                check_style(where, txt)
        if lords > 1:
            errors.append(f"advisor_tips/{h}: 'my lord' {lords} times (max 1)")
    return count


def check_evenings() -> int:
    data = json.loads((TEXT / "short_evenings.json").read_text(encoding="utf-8"))
    ids = [e["id"] for e in data["evenings"]]
    if len(set(ids)) != len(ids):
        errors.append("short_evenings: an id is used twice")
    for e in data["evenings"]:
        where = f"short_evenings/{e['id']}"
        lines = e["lines"]
        if not 2 <= len(lines) <= 3:
            errors.append(f"{where}: {len(lines)} lines (2-3)")
        if not any("{name}" in line for line in lines):
            errors.append(f"{where}: no {{name}}")
        for line in lines:
            if re.sub(r"\{name\}", "", line).count("{"):
                errors.append(f"{where}: unknown placeholder")
            if NO_PRONOUNS.search(line):
                errors.append(f"{where}: uses he/she, so it won't fit every unit")
            if len(line) > EVENING_LINE_MAX_CHARS:
                errors.append(f"{where}: line is {len(line)} characters (max {EVENING_LINE_MAX_CHARS})")
            check_style(where, line)
    return len(ids)


def check_advisors() -> int:
    data = json.loads((TEXT / "advisors.json").read_text(encoding="utf-8"))
    if len(data["intro"]) > 260:
        errors.append("advisors/intro: too long (max 260)")
    check_style("advisors/intro", data["intro"])
    if set(data["heroines"]) != set(HEROINES):
        errors.append("advisors: needs exactly the 8 heroines")
    for h, txt in data["heroines"].items():
        if len(txt) > 160:
            errors.append(f"advisors/{h}: {len(txt)} characters (max 160)")
        check_style(f"advisors/{h}", txt)
    return len(data["heroines"])


tips = check_tips()
advisors = check_advisors()
evenings = check_evenings()
if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"OK: {tips} advisor tips, {advisors} advisor blurbs, {evenings} short evenings")
