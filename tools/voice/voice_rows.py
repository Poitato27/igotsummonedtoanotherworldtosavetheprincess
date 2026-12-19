"""Adds a lines.csv row for every line the game voices from its text files, so bake.py can voice them:

- Heart scenes (game/data/text/hearts.json): every beat a heroine speaks. Only the words in quotes are spoken;
  the narration around them stays text. Key heart_<heart>_<beat number, 2 digits>, e.g. heart_1_03. The game
  plays it on that beat (EveningPlayer.voice_id).
- Fight barks (game/data/text/barks.json): key bark_<moment>_<n>, e.g. bark_first_cast_1 (FightBarks.voice_key).
 Rows you already have keep their tone, say and context; their text is
updated when the scene's words changed, so bake.py bakes them again. Safe to run any time.

  python tools/voice/voice_rows.py            # every heroine
  python tools/voice/voice_rows.py isolde     # one heroine
"""
from __future__ import annotations

import json
import re
import sys

import vocommon as V

HEARTS = V.ROOT / "game" / "data" / "text" / "hearts.json"
BARKS = V.ROOT / "game" / "data" / "text" / "barks.json"
BARK_TONES = {"first_cast": "determined", "elite_win": "triumphant", "heart_reached": "warm"}
BARK_CONTEXT = {"first_cast": "Fight bark: she casts her spell for the first time in a fight.",
                "elite_win": "Fight bark: the team just won the elite fight.",
                "heart_reached": "After a won fight: she has grown closer to you and asks to see you later."}
# Unit id -> voices.json speaker. Same map as the game's AudioDirector.SPEAKERS.
SPEAKERS = {
    "isolde": "KNIGHT_COMMANDER", "maren": "COURT_MAGE", "greta": "MERC_CAPTAIN", "elodie": "ROYAL_PHYSICIAN",
    "sera": "FLAME_SPELLBLADE", "wren": "GATE_WARDEN", "kes": "WILDFIRE_SCOUT", "astrid": "WINTER_DUCHESS",
}
QUOTE = re.compile(r"[\"\u201c]([^\"\u201d]+)[\"\u201d]")


def spoken(line: str) -> str:
    """The words in quotes, joined: '"Couldn't sleep?" She looks up. "Me neither."' -> 'Couldn't sleep? Me neither.'"""
    return " ".join(p.strip() for p in QUOTE.findall(line) if p.strip())


def main(argv: list[str]) -> int:
    hearts = json.loads(HEARTS.read_text(encoding="utf-8"))["hearts"]
    only = set(argv)
    rows = V.load_lines()
    have = {(r["speaker"], r["key"]): r for r in rows}
    added = changed = 0
    for who, scenes in hearts.items():
        if who not in SPEAKERS or (only and who not in only):
            continue
        sp = SPEAKERS[who]
        for heart, beats in scenes.items():
            for i, beat in enumerate(beats):
                if beat.get("who") != who:
                    continue
                text = spoken(beat.get("line", ""))
                if not text:
                    continue
                key = f"heart_{heart}_{i + 1:02d}"
                r = have.get((sp, key))
                if r is None:
                    r = {"speaker": sp, "key": key, "text": text, "tone": "calm", "say": "",
                         "context": f"Heart {heart} with {who.title()}, beat {i + 1}: {beat.get('line', '')[:160]}"}
                    rows.append(r)
                    have[(sp, key)] = r
                    added += 1
                elif r["text"] != text:
                    r["text"] = text
                    changed += 1
    def put(sp: str, key: str, text: str, tone: str, context: str) -> None:
        nonlocal added, changed
        r = have.get((sp, key))
        if r is None:
            r = {"speaker": sp, "key": key, "text": text, "tone": tone, "say": "", "context": context}
            rows.append(r)
            have[(sp, key)] = r
            added += 1
        elif r["text"] != text:
            r["text"] = text
            changed += 1

    barks = json.loads(BARKS.read_text(encoding="utf-8"))["lines"] if BARKS.exists() else {}
    for who, moments in barks.items():
        if who not in SPEAKERS or (only and who not in only):
            continue
        for moment, texts in moments.items():
            for i, text in enumerate(texts):
                put(SPEAKERS[who], f"bark_{moment}_{i + 1}", text, BARK_TONES.get(moment, "calm"),
                    BARK_CONTEXT.get(moment, "Fight bark."))
    V.save_lines(rows)
    print(f"{added} rows added, {changed} updated, {len(rows)} in {V.LINES.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
