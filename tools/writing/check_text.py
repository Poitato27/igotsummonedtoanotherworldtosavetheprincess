"""Check every word the player reads against docs/WRITING_STYLE.md: the text files in game/data/text/,
the text fields of the .tres data files, and the string literals in the game's .gd scripts.

Run: python tools/writing/check_text.py
Fails (exit 1) on missing keys, broken placeholders, banned phrases, hard words, words the GDD term list
rules out, "·"-joined fragments or runs of tiny sentences.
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
              "scrambling", "sturdiest", "sturdy", "fletching", "restringing", "sprig", "kneading", "battered", "beleaguered", "henceforth", "perchance"]
# Words the GDD term list (section 3) rules out, with the word to use instead.
WRONG_TERMS = {"front line": "front row", "back line": "back row", "not enough gold": "You need N more gold.",
               "frontline": "front row", "backline": "back row"}
NO_PRONOUNS = re.compile(r"\b(he|she|him|her|his|hers|himself|herself)\b", re.I)

errors = []


def check_style(where: str, text: str) -> None:
    low = text.lower()
    for w, use in WRONG_TERMS.items():
        if re.search(r"\b" + re.escape(w) + r"\b", low):
            errors.append(f"{where}: '{w}' (say '{use}')")
    if "\u00b7" in text:
        errors.append(f"{where}: '\u00b7'-joined fragments (write a sentence)")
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
    if "heroines" in data:
        errors.append("short_evenings: one shared pool only (Jorn, 18 Dec); no per-heroine evenings")
    if len(set(ids)) != len(ids):
        errors.append("short_evenings: an id is used twice")
    return len(ids)


def load(name: str) -> dict:
    return json.loads((TEXT / name).read_text(encoding="utf-8"))


ADULT = re.compile(r"^\[ADULT SCENE: [A-Z][a-z]+, [^\[\]]+\]$")


def check_beats(where: str, beats: list, allowed_who: set) -> None:
    for i, b in enumerate(beats):
        if "adult" in b:
            # A placeholder Jorn fills in for the adult content pack. The base game never shows it.
            if set(b) != {"adult"} or not ADULT.match(b["adult"]):
                errors.append(f"{where}[{i}]: an adult beat is only {{\"adult\": \"[ADULT SCENE: Name, context]\"}}")
            continue
        if b["who"] not in allowed_who:
            errors.append(f"{where}[{i}]: who '{b['who']}' is not allowed here")
        if not b["line"].strip():
            errors.append(f"{where}[{i}]: empty line")
        check_style(f"{where}[{i}]", b["line"])


def check_story() -> int:
    n = 0
    who = set(HEROINES) | {"", "you"}
    h = load("hearts.json")
    for hid, hearts in h["hearts"].items():
        if hid not in HEROINES:
            errors.append(f"hearts: unknown heroine {hid}")
        for num, beats in hearts.items():
            if num not in ("1", "2", "3", "4", "5"):
                errors.append(f"hearts/{hid}: heart {num} doesn't exist")
            check_beats(f"hearts/{hid}/{num}", beats, who)
            adult = [i for i, b in enumerate(beats) if "adult" in b]
            if num in ("1", "2") and adult:
                errors.append(f"hearts/{hid}/{num}: Hearts 1 and 2 are safe for work, no adult beat")
            if num in ("3", "4", "5"):
                if len(adult) != 1:
                    errors.append(f"hearts/{hid}/{num}: needs exactly one adult beat (GDD section 8)")
                elif not 0 < adult[0] < len(beats) - 1:
                    errors.append(f"hearts/{hid}/{num}: the adult beat needs a setup before it and a morning after it")
                elif hid.capitalize() not in beats[adult[0]]["adult"]:
                    errors.append(f"hearts/{hid}/{num}: the adult beat names the wrong heroine")
            # Favorite moments count only the beats the base game plays (adult beats are left out).
            beats = [b for b in beats if "adult" not in b]
            if not h["titles"].get(hid, {}).get(num):
                errors.append(f"hearts/{hid}/{num}: no title")
            favs = h["favorite_moments"].get(hid, {}).get(num, [])
            if not 1 <= len(favs) <= 2:
                errors.append(f"hearts/{hid}/{num}: needs 1 or 2 favorite moments")
            for f in favs:
                if not 0 <= f["from"] <= f["to"] < len(beats):
                    errors.append(f"hearts/{hid}/{num}: favorite moment '{f['title']}' is out of range")
            n += 1
    for hid in HEROINES:
        if "1" not in h["hearts"].get(hid, {}):
            errors.append(f"hearts/{hid}: Heart 1 is missing")
    a = load("arrival.json")
    if not 3 <= len(a["beats"]) <= 5:
        errors.append("arrival: 3 to 5 beats")
    check_beats("arrival", a["beats"], who)
    r = load("run_end_lines.json")["lines"]
    for hid in HEROINES:
        for k in ("won", "lost"):
            if not r.get(hid, {}).get(k):
                errors.append(f"run_end_lines/{hid}: no '{k}' line")
            else:
                check_style(f"run_end_lines/{hid}/{k}", r[hid][k])
    b = load("boss_lines.json")["bosses"]
    need = {"brannoc": {"intro", "half"}, "vex": {"intro", "half"},
            "malgrave": {"intro", "half", "final_stand", "defeat", "victory"}}
    for boss, keys in need.items():
        if set(b.get(boss, {})) != keys:
            errors.append(f"boss_lines/{boss}: keys should be {sorted(keys)}")
        for k, txt in b.get(boss, {}).items():
            check_style(f"boss_lines/{boss}/{k}", txt)
    d = load("dawn_lines.json")["lines"]
    for hid in HEROINES:
        for k in ("breached", "heavy_loss", "clean", "plain"):
            lines = d.get(hid, {}).get(k, [])
            if not lines:
                errors.append(f"dawn_lines/{hid}: no '{k}' lines")
            for txt in lines:
                check_style(f"dawn_lines/{hid}/{k}", txt)
    k = load("barks.json")["lines"]
    for hid in HEROINES:
        for key in ("first_cast", "elite_win", "heart_reached"):
            lines = k.get(hid, {}).get(key, [])
            if not lines:
                errors.append(f"barks/{hid}: no '{key}' lines")
            for txt in lines:
                check_style(f"barks/{hid}/{key}", txt)
                if len(txt) > 70:
                    errors.append(f"barks/{hid}/{key}: {len(txt)} characters (a bark bubble fits 70)")
    c = load("unit_chats.json")["chats"]
    others = {"nell", "lira", "tilly", "tobin", "hilde", "thalia", "dario", "magda", "agnes", "zara", "roland",
              "celeste"}
    if set(c) != others:
        errors.append(f"unit_chats: units differ: {sorted(set(c) ^ others)}")
    for u, steps in c.items():
        if set(steps) != {"1", "2"}:
            errors.append(f"unit_chats/{u}: needs steps 1 and 2")
        for k, txt in steps.items():
            words = len(txt.split())
            if not 25 <= words <= 55:
                errors.append(f"unit_chats/{u}/{k}: {words} words (about 40)")
            check_style(f"unit_chats/{u}/{k}", txt)
    return n


def check_why_voices() -> int:
    v = load("why_voices.json")["voices"]
    if set(v) != set(HEROINES):
        errors.append("why_voices: needs exactly the 8 heroines")
    for h, tails in v.items():
        for k in ("win", "loss"):
            t = tails.get(k, "")
            if not t:
                errors.append(f"why_voices/{h}: no '{k}' tail")
            elif len(t) > 60:
                errors.append(f"why_voices/{h}/{k}: {len(t)} characters (max 60)")
            check_style(f"why_voices/{h}/{k}", t)
    return len(v)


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


# ---------------------------------------------------------------- .tres text fields and .gd strings

GAME = ROOT / "game"
# Text fields of the data resources that the player reads.
TRES_FIELDS = {"display_name", "full_name", "text", "effect_text", "effect_texts", "about", "level_texts",
               "rule", "rule_text", "description", "title", "glyph_name", "ability_text"}
TRES_LINE = re.compile(r'^(\w+) = (.*)$')
TRES_STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')
# A .gd string is player text when it has a space and a letter, and isn't a path, a format-only string,
# code, or a dev/debug message.
GD_STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
GD_SKIP_LINE = re.compile(r'^\s*(#|##|print|push_error|push_warning|assert|printerr)|\b(print|push_error|push_warning|printerr|assert)\(')
GD_SKIP_DIRS = {"addons", "tests", "dev"}


def _unescape(t: str) -> str:
    return t.replace('\\"', '"').replace("\\n", " ").replace("\\t", " ")


def _is_player_text(t: str) -> bool:
    if " " not in t.strip() or not re.search(r"[A-Za-z]{2}", t):
        return False
    if t.startswith(("res://", "user://", "uid://")) or re.fullmatch(r"[%\w\s.,:/\-+()\[\]{}=<>]*%[sdf][\s\S]*", t) and not re.search(r"[A-Za-z]{3,} [A-Za-z]{3,}", t):
        return False
    if re.search(r"[;=]|\bfunc\b|\bvar\b|\[/?[a-z]+(=[^\]]*)?\]$", t) and not re.search(r"[A-Za-z]{3,} [A-Za-z]{3,}", t):
        return False
    return True


def check_tres() -> int:
    n = 0
    for f in sorted((GAME / "data").rglob("*.tres")):
        for line in f.read_text(encoding="utf-8").splitlines():
            m = TRES_LINE.match(line)
            if not m or m.group(1) not in TRES_FIELDS:
                continue
            for t in TRES_STRING.findall(m.group(2)):
                t = _unescape(t)
                if t.strip():
                    n += 1
                    check_style(f"{f.relative_to(ROOT)}:{m.group(1)}", t.replace("{v}", "6"))
    return n


def check_gd() -> int:
    n = 0
    for f in sorted(GAME.rglob("*.gd")):
        if GD_SKIP_DIRS & set(f.relative_to(GAME).parts):
            continue
        for i, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if GD_SKIP_LINE.search(line):
                continue
            code = line.split(" # ")[0]
            for t in GD_STRING.findall(code):
                t = _unescape(t)
                if not _is_player_text(t):
                    continue
                n += 1
                # Format holes and BBCode aren't words.
                plain = re.sub(r"%[-+0-9.]*[sdf]|\[/?[a-z]+(=[^\]]*)?\]|\{\w+\}", "N", t)
                check_style(f"{f.relative_to(ROOT)}:{i}", plain.strip())
    return n


def check_screen_tips() -> int:
    """tips.json: the first-time tips (one sentence each) and the tutorial's lines."""
    data = load("tips.json")
    n = 0
    for tid, t in data["tips"].items():
        where = f"tips/{tid}"
        if not t.get("name") or not t.get("text"):
            errors.append(f"{where}: needs a name and a text")
            continue
        txt = t["text"]
        n += 1
        if len(txt) > 140:
            errors.append(f"{where}: {len(txt)} characters (max 140)")
        if len(re.findall(r"[.!?](\s|$)", txt)) != 1 or not txt.endswith((".", "!", "?")):
            errors.append(f"{where}: a tip is one sentence")
        if "{" in txt or "\n" in txt:
            errors.append(f"{where}: tips have no placeholders or line breaks")
        check_style(where, txt)
    for k, txt in data["tutorial"].items():
        check_style(f"tips/tutorial/{k}", txt.replace("\n", " "))
    return n


tips = check_tips()
screen_tips = check_screen_tips()
advisors = check_advisors()
evenings = check_evenings()
hearts = check_story()
check_why_voices()
tres = check_tres()
gd = check_gd()
if errors:
    print("\n".join(errors))
    sys.exit(1)
print(f"OK: {tips} advisor tips, {screen_tips} screen tips, {advisors} advisor blurbs, {evenings} short evenings, {hearts} heart scenes, plus arrival, run end, boss, dawn, bark and chat lines, "
      f"{tres} data text fields and {gd} script strings")
