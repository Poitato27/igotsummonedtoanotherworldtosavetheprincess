"""Adds a row to lines.csv for every bark key a speaker still lacks (bark_keys.toml), with empty text and its
context, and fills empty context cells. Never changes text you wrote. Safe to run any time.

  python tools/voice/scaffold.py
"""
from __future__ import annotations

import vocommon as V


def main() -> None:
    rows = V.load_lines()
    have = {(r["speaker"], r["key"]): r for r in rows}
    added = 0
    for sp, keys in V.expected_keys().items():
        for key, ctx in keys:
            r = have.get((sp, key))
            if r is None:
                r = {"speaker": sp, "key": key, "text": "", "tone": "calm", "say": "", "context": ctx}
                rows.append(r)
                have[(sp, key)] = r
                added += 1
            elif not r["context"]:
                r["context"] = ctx
    V.save_lines(rows)
    print(f"{added} rows added, {len(rows)} in {V.LINES.name}")


if __name__ == "__main__":
    main()
