"""Check that the numbers in the marked tables of docs/GDD.md match the game data (GDD section 11, "One
source of truth"). A table is marked by an HTML comment on the line before it:

    <!-- gdd-check: buys -->        the buys in each building (kind icon, level, gold, wait)
    <!-- gdd-check: buildings -->   the 11 buildings (Renown to build, castle level needed)
    <!-- gdd-check: castle -->      castle levels (Renown)
    <!-- gdd-check: traits -->      traits (turns on at)

Run: python3 tools/review/gdd_numbers.py   (exit 1 when a number differs, or a marked table is missing)
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GDD = ROOT / "docs" / "GDD.md"
DATA = ROOT / "game" / "data"
KINDS = ("buys", "buildings", "castle", "traits")
# Rows in the buys table that aren't building buys in the data (Hang Out is its own system).
NOT_DATA = {"Hang Out"}
errors: list[str] = []


def tres_blocks(path: Path) -> list[dict]:
    """Every [sub_resource] / [resource] block of a .tres as key -> raw value."""
    out = []
    for blk in re.split(r"\n(?=\[)", path.read_text(encoding="utf-8")):
        d = {}
        for line in blk.splitlines()[1:]:
            m = re.match(r"^(\w+) = (.*)$", line)
            if m:
                d[m.group(1)] = m.group(2)
        out.append(d)
    return out


def s(v: str | None) -> str:
    if v is None:
        return ""
    m = re.search(r'"((?:[^"\\]|\\.)*)"', v)
    return m.group(1) if m else v


def ints(v: str | None) -> list[int]:
    v = v or ""
    m = re.search(r"Packed\w+Array\((.*)\)", v)
    if m:
        v = m.group(1)
    return [int(x) for x in re.findall(r"-?\d+", v)]


def buildings() -> dict:
    """display_name -> {"costs", "castle_level", "buys": {display_name: block}}"""
    out = {}
    for f in sorted((DATA / "buildings").glob("*.tres")):
        blocks = tres_blocks(f)
        res = [b for b in blocks if "level_texts" in b or "glyph" in b]
        if not res:
            continue
        r = res[-1]
        buys = {s(b["display_name"]): b for b in blocks if "display_name" in b and "kind" in b or
                ("display_name" in b and "prices" in b)}
        out[s(r.get("display_name"))] = {"costs": ints(r.get("costs")),
                                         "castle_level": ints(r.get("castle_level_needed", "1"))[0], "buys": buys}
    return out


def tables() -> dict:
    """kind -> list of rows (each a list of cells) of the table after its marker."""
    lines = GDD.read_text(encoding="utf-8").splitlines()
    out = {}
    for i, line in enumerate(lines):
        m = re.match(r"^<!-- gdd-check: (\w+) -->$", line.strip())
        if not m:
            continue
        rows = []
        j = i + 1
        while j < len(lines) and not lines[j].startswith("|"):
            j += 1
        while j < len(lines) and lines[j].startswith("|"):
            cells = [c.strip() for c in lines[j].strip().strip("|").split("|")]
            if not all(re.fullmatch(r":?-+:?", c) for c in cells):
                rows.append(cells)
            j += 1
        out[m.group(1)] = rows[1:]   # without the header
    for k in KINDS:
        if k not in out:
            errors.append(f"GDD: no table marked <!-- gdd-check: {k} -->")
    return out


def plain(name: str) -> str:
    return re.sub(r"[*🌙🚩]|\(level \d\)", "", name).strip()


def check_buys(rows: list, bld: dict) -> None:
    seen = set()
    for row in rows:
        b_name, buy_cell, _what, gold, often = row[:5]
        name = plain(buy_cell)
        if name in NOT_DATA:
            continue
        b = bld.get(b_name)
        if b is None:
            errors.append(f"buys: no building '{b_name}' in the data")
            continue
        d = b["buys"].get(name)
        if d is None:
            errors.append(f"buys: {b_name} has no buy '{name}' in the data")
            continue
        seen.add((b_name, name))
        where = f"buys/{name}"
        kind = re.sub(r'[&"]', "", d.get("kind", "night"))
        want = "night" if "🌙" in buy_cell else ("run" if "🚩" in buy_cell else "now")
        if kind != want:
            errors.append(f"{where}: the GDD icon says a {want} buy, the data says {kind}")
        lvl = re.search(r"\(level (\d)\)", buy_cell)
        if int(lvl.group(1) if lvl else 1) != ints(d.get("level_needed", "1"))[0]:
            errors.append(f"{where}: level {lvl.group(1) if lvl else 1} in the GDD, {d.get('level_needed', 1)} in the data")
        prices = ints(d.get("prices", "0"))
        step = ints(d.get("price_step", "0"))[0]
        g = [0] if gold.lower().startswith("free") else ints(gold)
        if prices[0] not in g:
            errors.append(f"{where}: gold '{gold}' doesn't have the data's first price {prices[0]}")
        if ", then " in gold:
            nums = ints(gold.split(".")[0])
            full = [prices[i] if i < len(prices) else prices[-1] + step * (i - len(prices) + 1) for i in range(len(nums))]
            if nums != full:
                errors.append(f"{where}: prices {nums} in the GDD, {full} in the data")
        more = re.search(r"costs (\d+) more", gold)
        if more and int(more.group(1)) != step:
            errors.append(f"{where}: each one after costs {more.group(1)} more in the GDD, {step} in the data")
        w = re.search(r"[Ww]ait (\d+) nights?", often)
        waits = ints(d.get("waits", "")) or [ints(d.get("wait", "0"))[0]] * 3
        if w and int(w.group(1)) != waits[0]:
            errors.append(f"{where}: wait {w.group(1)} in the GDD, {waits[0]} in the data")
        lw = re.search(r"\((\d) (?:from|at) level (\d)\)", often)
        if lw and waits[int(lw.group(2)) - 1] != int(lw.group(1)):
            errors.append(f"{where}: wait at level {lw.group(2)} is {lw.group(1)} in the GDD, {waits[int(lw.group(2)) - 1]} in the data")
    for b_name, b in bld.items():
        for name in b["buys"]:
            if name != "Upgrade Keep" and (b_name, name) not in seen:
                errors.append(f"buys: {b_name}'s '{name}' is in the data but not in the GDD table")


def check_buildings(rows: list, bld: dict) -> None:
    for row in rows:
        name = plain(row[0])
        b = bld.get(name)
        if b is None:
            errors.append(f"buildings: no building '{name}' in the data")
            continue
        get = row[1]
        if get.lower().startswith("free"):
            continue
        n = ints(get)
        if not n or not b["costs"] or n[0] != b["costs"][0]:
            errors.append(f"buildings/{name}: '{get}' but the data costs {b['costs'][:1]}")
        cl = re.search(r"castle level (\d)", get)
        if int(cl.group(1) if cl else 1) != b["castle_level"]:
            errors.append(f"buildings/{name}: castle level {cl.group(1) if cl else 1} in the GDD, {b['castle_level']} in the data")


def check_castle(rows: list) -> None:
    src = (ROOT / "game" / "src" / "castle" / "castle.gd").read_text(encoding="utf-8")
    prices = ints(re.search(r"LEVEL_PRICES: Array\[int\] = \[([^\]]*)\]", src).group(1))
    for row in rows:
        lvl = int(row[0])
        if lvl >= 2 and (not ints(row[1]) or ints(row[1])[0] != prices[lvl - 2]):
            errors.append(f"castle/{lvl}: '{row[1]}' Renown in the GDD, {prices[lvl - 2]} in castle.gd")


def check_traits(rows: list) -> None:
    traits = {}
    for f in (DATA / "traits").glob("*.tres"):
        for b in tres_blocks(f):
            if "tiers" in b:
                traits[s(b["display_name"])] = ints(b["tiers"])
    for row in rows:
        name = plain(row[0])
        if name not in traits:
            errors.append(f"traits: no trait '{name}' in the data")
        elif ints(row[1]) != traits[name]:
            errors.append(f"traits/{name}: turns on at {ints(row[1])} in the GDD, {traits[name]} in the data")


def main() -> int:
    t = tables()
    bld = buildings()
    if "buys" in t:
        check_buys(t["buys"], bld)
    if "buildings" in t:
        check_buildings(t["buildings"], bld)
    if "castle" in t:
        check_castle(t["castle"])
    if "traits" in t:
        check_traits(t["traits"])
    if errors:
        print("\n".join(errors))
        return 1
    print(f"OK: the GDD's marked tables match the data ({', '.join(f'{len(v)} {k}' for k, v in t.items())})")
    return 0


sys.exit(main())
