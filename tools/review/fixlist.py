#!/usr/bin/env python3
"""Fix list check: docs/review/fixlist.md is the one list of review items (Flagship's "panel fix list").

    python3 tools/review/fixlist.py            # check the list (CI runs this), exit 1 on a problem
    python3 tools/review/fixlist.py --open     # print the items still to do, by area

Rules it checks (docs/review/README.md, "The fix list"):
- every item id is unique and looks like R<round>-<AREA>-<n>, for example R1-HUD-3
- AREA is one of the areas below
- Status is open, fixed, checked or wontfix
- a fixed or checked item says where it was fixed (a PR like #41 or a commit hash)
- a wontfix item gives a reason (who decided and why)
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

LIST = Path(__file__).resolve().parents[2] / "docs" / "review" / "fixlist.md"
AREAS = {"FIGHT", "PREP", "HUD", "DAY", "TALK", "META", "MENU", "TUT", "ART", "ANIM", "SOUND", "VOICE",
         "WORDS", "RULES", "CODE", "PERF", "SAVE", "INPUT", "DOCS"}
STATUSES = {"open", "fixed", "checked", "wontfix"}
ID_RE = re.compile(r"^R(\d+)-([A-Z]+)-(\d+)$")
WHERE_RE = re.compile(r"(#\d+|\b[0-9a-f]{7,40}\b)")
COLS = ["ID", "Area", "Shot or screen", "Problem", "Done when", "Status", "Fixed in"]


def rows(text: str) -> list[tuple[int, list[str]]]:
    out: list[tuple[int, list[str]]] = []
    in_table = False
    for i, line in enumerate(text.splitlines(), 1):
        s = line.strip()
        if not s.startswith("|"):
            in_table = False
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        if cells and cells[0] == "ID":
            in_table = True
            if cells != COLS:
                out.append((i, ["__BADHEADER__"] + cells))
            continue
        if not in_table or set(s) <= set("|-: "):
            continue
        out.append((i, cells))
    return out


def main() -> int:
    if not LIST.exists():
        print(f"missing {LIST}")
        return 1
    errors: list[str] = []
    seen: dict[str, int] = {}
    items: list[list[str]] = []
    for ln, c in rows(LIST.read_text(encoding="utf-8")):
        if c[0] == "__BADHEADER__":
            errors.append(f"line {ln}: table header must be | {' | '.join(COLS)} |")
            continue
        if len(c) != len(COLS):
            errors.append(f"line {ln}: {len(c)} cells, need {len(COLS)}")
            continue
        iid, area, _shot, problem, done_when, status, where = c
        m = ID_RE.match(iid)
        if not m:
            errors.append(f"line {ln}: id '{iid}' should look like R1-HUD-3")
        elif m.group(2) != area:
            errors.append(f"line {ln}: id {iid} has area {m.group(2)}, the Area cell says {area}")
        if area not in AREAS:
            errors.append(f"line {ln}: area '{area}' is not one of {', '.join(sorted(AREAS))}")
        if iid in seen:
            errors.append(f"line {ln}: id {iid} is also on line {seen[iid]}")
        seen[iid] = ln
        if not problem or not done_when:
            errors.append(f"line {ln}: {iid} needs a Problem and a Done when")
        st = status.lower()
        if st not in STATUSES:
            errors.append(f"line {ln}: {iid} status '{status}' is not one of {', '.join(sorted(STATUSES))}")
        if st in ("fixed", "checked") and not WHERE_RE.search(where):
            errors.append(f"line {ln}: {iid} is {st} but Fixed in has no PR (#41) or commit hash")
        if st == "wontfix" and len(where) < 8:
            errors.append(f"line {ln}: {iid} is wontfix; say who decided and why in Fixed in")
        items.append(c)

    if "--open" in sys.argv:
        by_area: dict[str, list[list[str]]] = {}
        for c in items:
            if c[5].lower() in ("open", "fixed"):
                by_area.setdefault(c[1], []).append(c)
        for area in sorted(by_area):
            print(f"{area}:")
            for c in by_area[area]:
                tag = "" if c[5].lower() == "open" else " (fixed, check in new shots)"
                print(f"  {c[0]}{tag}: {c[3]}  [done when: {c[4]}]")
        if not by_area:
            print("Nothing open.")

    for e in errors:
        print("FIXLIST:", e)
    counts = {s: sum(1 for c in items if c[5].lower() == s) for s in sorted(STATUSES)}
    print(f"fix list: {len(items)} items " + ", ".join(f"{k} {v}" for k, v in counts.items()))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
