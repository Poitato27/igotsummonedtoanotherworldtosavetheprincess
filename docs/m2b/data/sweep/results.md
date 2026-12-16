# M2b: difficulty sweep and formula tries (B2, 600–800 runs each)

Made by `tools/sim/report.py` from `docs/m2b/data/*.csv`. 95% ranges are Wilson ranges.

### sweep_B2_d1300: B2, difficulty 1300, 600 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 63.2% (59.2–66.9) | 40–60% | HIGH? |
| Fights won (D9) | 85.6% (85.1–86.2) | 75–85% | HIGH |
| Fights 1–2 of night 1 won (D9) | 72.8% (70.2–75.3) | 90%+ | LOW |
| Runs with 3–7 fights lost (D8) | 69.0% (65.2–72.6) | most runs | — |
| Fights lost per run | median 4, mean 3.77 | B2: 3–7 | — |

Fights won by night: night 1: 87.2% (86.1–88.3); night 2: 94.2% (93.4–94.9); night 3: 83.1% (81.9–84.2); night 4: 77.5% (76.1–78.8)

Runs won by partner: court_mage 41.7% (30.1–54.3); flame_spellblade 73.8% (63.2–82.1); gate_warden 48.1% (37.6–58.9); knight_commander 81.2% (71.3–88.3); merc_captain 55.6% (44.1–66.5); royal_physician 53.4% (42.1–64.4); wildfire_scout 48.8% (38.3–59.4); winter_duchess 100.0% (94.9–100.0)

### sweep_B2_d1700: B2, difficulty 1700, 600 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 19.5% (16.5–22.9) | 40–60% | LOW |
| Fights won (D9) | 72.9% (72.1–73.7) | 75–85% | LOW |
| Fights 1–2 of night 1 won (D9) | 52.1% (49.3–54.9) | 90%+ | LOW |
| Runs with 3–7 fights lost (D8) | 82.8% (79.6–85.6) | most runs | — |
| Fights lost per run | median 6, mean 5.95 | B2: 3–7 | — |

Fights won by night: night 1: 73.1% (71.6–74.5); night 2: 85.3% (84.2–86.3); night 3: 65.5% (63.9–67.0); night 4: 59.1% (56.8–61.3)

Runs won by partner: court_mage 3.3% (0.9–11.4); flame_spellblade 23.8% (15.8–34.1); gate_warden 6.2% (2.7–13.6); knight_commander 28.7% (20.0–39.5); merc_captain 15.3% (8.8–25.3); royal_physician 11.0% (5.7–20.2); wildfire_scout 2.4% (0.7–8.5); winter_duchess 65.3% (53.8–75.2)

### sweep_B2_d2200: B2, difficulty 2200, 600 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 4.2% (2.8–6.1) | 40–60% | LOW |
| Fights won (D9) | 57.3% (56.3–58.3) | 75–85% | LOW |
| Fights 1–2 of night 1 won (D9) | 27.9% (25.5–30.5) | 90%+ | LOW |
| Runs with 3–7 fights lost (D8) | 68.3% (64.5–71.9) | most runs | — |
| Fights lost per run | median 7, mean 6.99 | B2: 3–7 | — |

Fights won by night: night 1: 53.5% (51.9–55.2); night 2: 70.0% (68.6–71.5); night 3: 42.9% (40.8–45.1); night 4: 45.4% (40.8–50.0)

Runs won by partner: court_mage 0.0% (0.0–6.0); flame_spellblade 2.5% (0.7–8.7); gate_warden 0.0% (0.0–4.5); knight_commander 3.8% (1.3–10.5); merc_captain 1.4% (0.2–7.5); royal_physician 2.7% (0.8–9.5); wildfire_scout 0.0% (0.0–4.5); winter_duchess 23.6% (15.3–34.6)

### sweep_B2_d700: B2, difficulty 700, 600 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 99.8% (99.1–100.0) | 40–60% | HIGH |
| Fights won (D9) | 98.9% (98.7–99.0) | 75–85% | HIGH |
| Fights 1–2 of night 1 won (D9) | 98.8% (97.9–99.2) | 90%+ | PASS |
| Runs with 3–7 fights lost (D8) | 2.3% (1.4–3.9) | most runs | — |
| Fights lost per run | median 0, mean 0.31 | B2: 3–7 | — |

Fights won by night: night 1: 99.4% (99.1–99.6); night 2: 99.7% (99.5–99.8); night 3: 99.0% (98.7–99.3); night 4: 97.7% (97.2–98.1)

Runs won by partner: court_mage 100.0% (94.0–100.0); flame_spellblade 100.0% (95.4–100.0); gate_warden 100.0% (95.5–100.0); knight_commander 100.0% (95.4–100.0); merc_captain 98.6% (92.5–99.8); royal_physician 100.0% (95.0–100.0); wildfire_scout 100.0% (95.5–100.0); winter_duchess 100.0% (94.9–100.0)

### try1_B2: B2, difficulty 1000, budget_base=-4;budget_night_add=0;budget_night_per_fight=6;budget_per_fight=8;budget_pm_by_night=1000 1000 1000 1000;elite_budget_pm=1000, 800 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 57.1% (53.7–60.5) | 40–60% | NEAR |
| Fights won (D9) | 84.6% (84.1–85.1) | 75–85% | NEAR |
| Fights 1–2 of night 1 won (D9) | 91.4% (89.9–92.7) | 90%+ | NEAR |
| Runs with 3–7 fights lost (D8) | 66.9% (63.5–70.0) | most runs | — |
| Fights lost per run | median 4, mean 4.02 | B2: 3–7 | — |

Fights won by night: night 1: 86.0% (85.0–86.9); night 2: 89.4% (88.6–90.2); night 3: 88.7% (87.8–89.5); night 4: 74.0% (72.8–75.2)

Runs won by partner: court_mage 46.5% (37.0–56.2); flame_spellblade 58.2% (48.0–67.8); gate_warden 44.3% (34.8–54.2); knight_commander 64.9% (54.8–73.8); merc_captain 52.4% (43.7–60.9); royal_physician 57.7% (48.1–66.7); wildfire_scout 43.0% (33.4–53.2); winter_duchess 91.7% (84.4–95.7)

### try2_B2: B2, difficulty 1000, budget_base=-4;budget_night_add=0;budget_night_per_fight=6;budget_per_fight=8;budget_pm_by_night=1000 1120 1100 1000;elite_budget_pm=1000, 800 runs

| Check | Result (95% range) | Band | Verdict |
|---|---|---|---|
| Runs won (D8) | 46.8% (43.3–50.2) | 40–60% | PASS |
| Fights won (D9) | 81.7% (81.2–82.3) | 75–85% | PASS |
| Fights 1–2 of night 1 won (D9) | 91.4% (89.9–92.7) | 90%+ | NEAR |
| Runs with 3–7 fights lost (D8) | 73.6% (70.5–76.6) | most runs | — |
| Fights lost per run | median 5, mean 4.55 | B2: 3–7 | — |

Fights won by night: night 1: 86.0% (85.0–86.9); night 2: 82.1% (81.1–83.1); night 3: 82.9% (81.9–83.9); night 4: 75.3% (74.0–76.5)

Runs won by partner: court_mage 39.4% (30.3–49.2); flame_spellblade 45.1% (35.2–55.3); gate_warden 33.0% (24.4–42.8); knight_commander 56.4% (46.3–66.0); merc_captain 37.3% (29.4–46.0); royal_physician 47.1% (37.8–56.6); wildfire_scout 31.2% (22.7–41.2); winter_duchess 87.5% (79.4–92.7)

