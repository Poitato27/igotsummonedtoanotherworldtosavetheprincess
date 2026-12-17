#!/usr/bin/env python3
"""G1 tuning report (GDD §8c steps 1-5): reads full-run CSVs (tests/sim/run_sim.gd mode=full) and prints
the numbers the v1.9 bands need, with 95% ranges.

    python3 tools/sim/g1_report.py docs/g1/data/run3_off.csv [more.csv ...]
"""
import csv
import math
import statistics
import sys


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
    return f"{p * 100:.1f}% ({lo * 100:.0f}-{hi * 100:.0f})"


def summary(path):
    rows = list(csv.DictReader(open(path)))
    n = len(rows)
    if n == 0:
        return {"name": path, "n": 0}
    won = sum(int(r["won_run"]) for r in rows)
    fw = sum(int(r["fights_won"]) for r in rows)
    fl = sum(int(r["fights_lost"]) for r in rows)
    first2 = [0, 0]
    for r in rows:
        nights = r["wins"].split("|")
        if nights and len(nights[0]) >= 2:
            first2[0] += int(nights[0][0]) + int(nights[0][1])
            first2[1] += 2
    bb = sum(int(r["bosses_beaten"]) for r in rows)
    bf = sum(int(r["bosses_fought"]) for r in rows)
    out = {"name": path.split("/")[-1].replace(".csv", ""), "n": n, "runs": pct(won, n), "run_pm": won * 1000 // n,
           "fights": pct(fw, fw + fl), "f12": pct(*first2), "bosses": pct(bb, max(1, bf))}
    lost_fights = [int(r["fights_lost"]) for r in rows]
    out["lost_median"] = statistics.median(lost_fights)
    if "close_wins" in rows[0]:
        cw = sum(int(r["close_wins"]) for r in rows)
        nw = sum(int(r["n24_wins"]) for r in rows)
        out["close"] = pct(cw, max(1, nw))
        if "few_alive" in rows[0]:
            out["few_alive"] = pct(sum(int(r["few_alive"]) for r in rows), max(1, nw))
            ticks = [int(x) for r in rows for x in r["win_ticks"].split()]
            out["win_s_median"] = statistics.median(ticks) / 20 if ticks else 0
        out["timeouts"] = pct(sum(int(r["timeouts"]) for r in rows), fw + fl)
        cof = [int(x) for r in rows for x in r["coffers"].split()]
        out["coffers_med"] = statistics.median(cof) if cof else 0
        out["gold_end_med"] = statistics.median(int(r["gold_end"]) for r in rows)
        d3 = [int(r["castle_after"].split()[1]) for r in rows if len(r["castle_after"].split()) >= 2]
        d4 = [int(r["castle_after"].split()[2]) for r in rows if len(r["castle_after"].split()) >= 3]
        out["castle_d3"] = statistics.median(d3) / 10 if d3 else 0
        out["castle_d4"] = statistics.median(d4) / 10 if d4 else 0
        hurt = sum(1 for r in rows if any(int(x) < 750 for x in r["castle_after"].split()[:3] if int(x) > 0))
        out["hurt_before_d4"] = pct(hurt, n)
        # D37: lost runs lost on one fight that took >= 50% of the starting castle.
        lost = [r for r in rows if r["won_run"] == "0"]
        out["d37"] = pct(sum(1 for r in lost if int(r["max_hit_pm"]) >= 500), max(1, len(lost)))
    if rows and "last_prep_gold" in rows[0]:
        out["last_gold_med"] = statistics.median(int(r["last_prep_gold"]) for r in rows)
    return out


KEYS = ["n", "runs", "fights", "f12", "bosses", "lost_median", "close", "few_alive", "win_s_median", "timeouts", "castle_d3", "castle_d4",
        "hurt_before_d4", "d37", "coffers_med", "gold_end_med", "last_gold_med"]

if __name__ == "__main__":
    res = [summary(p) for p in sys.argv[1:]]
    print("| sim | " + " | ".join(KEYS) + " |")
    print("|---" * (len(KEYS) + 1) + "|")
    for r in res:
        print(f"| {r['name']} | " + " | ".join(str(r.get(k, "")) for k in KEYS) + " |")
