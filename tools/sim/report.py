#!/usr/bin/env python3
"""Turns the big test run CSVs (docs/m2b/data/*.csv) into rates with 95% ranges (Wilson).

    python3 tools/sim/report.py [docs/m2b/data] > docs/m2b/results.md

A band passes only when the whole 95% range is inside it (GDD §8c test standard).
"""
import csv
import math
import statistics
import sys
from pathlib import Path


def wilson(k, n, z=1.96):
    if n == 0:
        return (0.0, 0.0, 0.0)
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return (p, max(0.0, c - h), min(1.0, c + h))


def pct(k, n):
    p, lo, hi = wilson(k, n)
    return f"{p * 100:.1f}% ({lo * 100:.1f}–{hi * 100:.1f})"


def verdict(k, n, lo_band, hi_band):
    p, lo, hi = wilson(k, n)
    if lo >= lo_band and hi <= hi_band:
        return "PASS"
    if hi < lo_band:
        return "LOW"
    if lo > hi_band:
        return "HIGH"
    if p < lo_band:
        return "LOW?"
    if p > hi_band:
        return "HIGH?"
    return "NEAR"


def rows(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def runs_section(name, rs, out):
    n = len(rs)
    won = sum(int(r["won_run"]) for r in rs)
    fights = [r["wins"].split("|") for r in rs]
    fw = sum(int(r["fights_won"]) for r in rs)
    ft = fw + sum(int(r["fights_lost"]) for r in rs)
    early_k = early_n = 0
    for nights in fights:
        if nights and nights[0]:
            for x in nights[0][:2]:
                early_n += 1
                early_k += x == "1"
    losses = [int(r["fights_lost"]) for r in rs]
    in_band = sum(1 for x in losses if 3 <= x <= 7)
    bot = rs[0]["bot"] if rs else "?"
    diff = rs[0]["difficulty"] if rs else "?"
    tag = rs[0].get("cfg", "") if rs else ""
    out.append(f"### {name}: {bot}, difficulty {diff}{', ' + tag if tag else ''}, {n} runs\n")
    out.append("| Check | Result (95% range) | Band | Verdict |")
    out.append("|---|---|---|---|")
    if bot == "B2":
        out.append(f"| Runs won (D8) | {pct(won, n)} | 40–60% | {verdict(won, n, .40, .60)} |")
        out.append(f"| Fights won (D9) | {pct(fw, ft)} | 75–85% | {verdict(fw, ft, .75, .85)} |")
        out.append(f"| Fights 1–2 of night 1 won (D9) | {pct(early_k, early_n)} | 90%+ | {verdict(early_k, early_n, .90, 1.0)} |")
        out.append(f"| Runs with 3–7 fights lost (D8) | {pct(in_band, n)} | most runs | — |")
    elif bot == "B0":
        out.append(f"| Runs won (D8) | {pct(won, n)} | under 10% | {verdict(won, n, 0, .10)} |")
        out.append(f"| Fights won | {pct(fw, ft)} | — | — |")
    else:
        out.append(f"| Runs won | {pct(won, n)} | — | — |")
        out.append(f"| Fights won | {pct(fw, ft)} | — | — |")
    out.append(f"| Fights lost per run | median {statistics.median(losses):g}, mean {statistics.mean(losses):.2f} | B2: 3–7 | — |")
    out.append("")
    # Per night fight win rate.
    per = []
    for night in range(4):
        k = t = 0
        for nights in fights:
            if night < len(nights):
                t += len(nights[night])
                k += nights[night].count("1")
        per.append(f"night {night + 1}: {pct(k, t)}")
    out.append("Fights won by night: " + "; ".join(per) + "\n")
    # Run win rate by partner.
    by = {}
    for r in rs:
        by.setdefault(r["partner"], [0, 0])
        by[r["partner"]][0] += int(r["won_run"])
        by[r["partner"]][1] += 1
    out.append("Runs won by partner: " + "; ".join(f"{p} {pct(k, t)}" for p, (k, t) in sorted(by.items())) + "\n")


def chase_section(name, rs, out):
    n = len(rs)
    valid = [r for r in rs if r["target"]]
    cost = rs[0]["cost"] if rs else "?"
    night = rs[0]["night"] if rs else "?"
    level = rs[0]["level"] if rs else "?"
    gold = rs[0]["gold"] if rs else "?"
    partners = sorted({r["partner"] for r in rs})
    out.append(f"### {name}: {cost}-cost, night {night}, start level {level}, {gold} gold, partner {', '.join(partners) if len(partners) < 3 else 'random'} ({len(valid)} nights with a target of {n})\n")
    v = len(valid)
    out.append("| Check | Result (95% range) |")
    out.append("|---|---|")
    by5 = sum(1 for r in valid if 0 < int(r["first2"]) <= 5)
    end2 = sum(1 for r in valid if int(r["first2"]) > 0)
    end3 = sum(1 for r in valid if int(r["first3"]) > 0)
    out.append(f"| 2★ by fight 5 | {pct(by5, v)} |")
    out.append(f"| 2★ by night end | {pct(end2, v)} |")
    out.append(f"| 3★ by night end | {pct(end3, v)} |")
    bands = []
    if name.startswith("d10") and cost == "3":
        bands.append(("D10: 2★ by fight 5", by5, .60, 1.0))
    if name.startswith("d10") and cost == "4":
        bands.append(("D10: 2★ before the big fight, GDD v1.7", end2, .50, .75))
        bands.append(("D10: 2★ before the big fight, proposed (gdd-changes.md)", end2, .55, .80))
    if name.startswith("d13") and cost == "1":
        bands.append(("D13: 3★ by night end", end3, .40, .65))
    if name.startswith("d13") and cost == "3":
        bands.append(("D13: 3★ by night end", end3, 0.0, .35))
    for label, k, lo, hi in bands:
        out.append(f"| **{label}** (band {lo * 100:.0f}–{hi * 100:.0f}%) | {pct(k, v)} **{verdict(k, v, lo, hi)}** |")
    hits = [int(r["spent3"]) for r in valid if int(r["first3"]) > 0]
    if hits:
        rich = sum(1 for x in hits if x >= 30)
        out.append(f"| Gold spent to reach 3★ (buys + rerolls − sells) | median {statistics.median(hits):g}; 30+ in {pct(rich, len(hits))} |")
    out.append("")


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "docs/m2b/data")
    out = ["# M2b big test run results", "", "Made by `tools/sim/report.py` from `docs/m2b/data/*.csv`. 95% ranges are Wilson ranges.", ""]
    for p in sorted(folder.glob("*.csv")):
        rs = rows(p)
        if not rs:
            continue
        if "won_run" in rs[0]:
            runs_section(p.stem, rs, out)
        else:
            chase_section(p.stem, rs, out)
    print("\n".join(out))


if __name__ == "__main__":
    main()
