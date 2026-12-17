#!/usr/bin/env python3
"""Fails (exit 1) when a full-run CSV's run win rate is outside a band (point estimate, in %).

    python3 tools/sim/band.py docs/g1/data/d94.csv 45 55
"""
import csv
import sys

rows = list(csv.DictReader(open(sys.argv[1])))
lo, hi = float(sys.argv[2]), float(sys.argv[3])
rate = 100.0 * sum(int(r["won_run"]) for r in rows) / max(1, len(rows))
ok = lo <= rate <= hi
print(f"{sys.argv[1]}: {len(rows)} runs, run wins {rate:.1f}% (band {lo:g}-{hi:g}%): {'PASS' if ok else 'FAIL'}")
sys.exit(0 if ok else 1)
