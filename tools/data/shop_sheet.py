"""Builds the M2a shop math spreadsheet (GDD §4 shop math box, D10, D13).

    python3 tools/data/shop_sheet.py docs/m2a out.xlsx

Reads the CSVs that tests/sim/shop_math.gd writes. The Odds and Gold sheets use live formulas:
change a yellow cell and the rest follows.
"""
import csv
import sys
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment
from openpyxl.utils import get_column_letter

src, out = sys.argv[1], sys.argv[2]
INPUT = PatternFill("solid", fgColor="FFF2B3")
HEAD = Font(bold=True)
ODDS = [[75, 25, 0, 0, 0], [55, 30, 15, 0, 0], [40, 35, 20, 5, 0], [25, 35, 30, 10, 0], [18, 27, 35, 18, 2], [10, 18, 30, 30, 12]]
NORMAL = [5, 4, 4, 3, 2]
COPIES = [10, 15, 12, 10, 9]

wb = Workbook()
ws = wb.active
ws.title = "Read me"
for i, line in enumerate([
    "Shop math for M2a (GDD §4, decisions D10 and D13).",
    "Yellow cells are inputs. Everything else is a formula or comes from the shop-only script.",
    "Odds: the shop odds by level, and the short-tier rule when your partner takes a slot.",
    "Copies: copies per unit and per cost tier tonight.",
    "Cost to star: gold to get one unit to 2 and 3 stars at a fixed level (2,000 tries each, real shop code).",
    "D13: the all-in reroll bot, once for a partner of each cost 1-5 (2,000 nights each).",
    "Gold: how much gold comes in during a night (GDD §3).",
    "Made by tests/sim/shop_math.gd (numbers) and tools/data/shop_sheet.py (this file).",
], start=1):
    ws.cell(i, 1, line)
ws.column_dimensions["A"].width = 110

# ---- Odds with the short-tier rule
ws = wb.create_sheet("Odds")
ws["A1"] = "Partner cost (1-5)"; ws["A1"].font = HEAD
ws["B1"] = 3; ws["B1"].fill = INPUT
ws["A3"] = "Units tonight by cost"; ws["A3"].font = HEAD
ws["A4"] = "Normal list"
ws["A5"] = "Tonight (partner out)"
for c in range(5):
    col = get_column_letter(c + 2)
    ws.cell(2, c + 2, f"Cost {c + 1}").font = HEAD
    ws.cell(4, c + 2, NORMAL[c]).fill = INPUT
    ws.cell(5, c + 2, f"={col}4-IF($B$1={c + 1},1,0)")
ws["A7"] = "Table odds % (GDD §4)"; ws["A7"].font = HEAD
ws["H7"] = "Odds % after the short-tier rule"; ws["H7"].font = HEAD
for c in range(5):
    ws.cell(8, c + 2, f"Cost {c + 1}").font = HEAD
    ws.cell(8, c + 9, f"Cost {c + 1}").font = HEAD
ws.cell(8, 1, "Level").font = HEAD
ws.cell(8, 8, "Level").font = HEAD
ws.cell(8, 14, "Check (sum)").font = HEAD
for r, row in enumerate(ODDS):
    rr = 9 + r
    ws.cell(rr, 1, r + 3)
    ws.cell(rr, 8, r + 3)
    for c in range(5):
        ws.cell(rr, c + 2, row[c]).fill = INPUT
    # freed = sum over short tiers of odds*(1-n/normal); share base = sum of odds of tiers not short
    freed = "+".join(f"IF({get_column_letter(k + 2)}$5<{get_column_letter(k + 2)}$4,{get_column_letter(k + 2)}{rr}*(1-{get_column_letter(k + 2)}$5/{get_column_letter(k + 2)}$4),0)" for k in range(5))
    base = "+".join(f"IF({get_column_letter(k + 2)}$5<{get_column_letter(k + 2)}$4,0,{get_column_letter(k + 2)}{rr})" for k in range(5))
    for c in range(5):
        col = get_column_letter(c + 2)
        ws.cell(rr, c + 9, f"=ROUND(IF({col}$5<{col}$4,{col}{rr}*{col}$5/{col}$4,{col}{rr}+IF(({base})=0,0,({freed})*{col}{rr}/({base}))),2)")
    ws.cell(rr, 14, f"=SUM(I{rr}:M{rr})")
ws["A16"] = "Chance of one unit in a shop slot = tier odds x (its copies left / all copies left in that tier)."
for col in range(1, 15):
    ws.column_dimensions[get_column_letter(col)].width = 12
ws.column_dimensions["A"].width = 24

# ---- Copies
ws = wb.create_sheet("Copies")
for c, h in enumerate(["Cost", "Copies per unit", "Units tonight (partner out)", "Copies in the tier", "Copies for 2 stars", "Copies for 3 stars"]):
    ws.cell(1, c + 1, h).font = HEAD
for c in range(5):
    r = c + 2
    ws.cell(r, 1, c + 1)
    ws.cell(r, 2, COPIES[c]).fill = INPUT
    ws.cell(r, 3, f"=Odds!{get_column_letter(c + 2)}5")
    ws.cell(r, 4, f"=B{r}*C{r}")
    ws.cell(r, 5, 3)
    ws.cell(r, 6, 9)
for col in range(1, 7):
    ws.column_dimensions[get_column_letter(col)].width = 26

# ---- Cost to star
ws = wb.create_sheet("Cost to star")
rows = list(csv.reader(open(f"{src}/shop_math_cost_table.csv")))
heads = ["Level", "Cost", "Unit tried", "Median gold to 2 stars", "Median gold to 3 stars", "Gold for 9 in 10 tries (3 stars)"]
for c, h in enumerate(heads):
    ws.cell(1, c + 1, h).font = HEAD
for r, row in enumerate(rows[1:], start=2):
    for c, v in enumerate(row):
        ws.cell(r, c + 1, int(v) if v.isdigit() else (v if v else "can't buy"))
ws.cell(len(rows) + 2, 1, "Counts every reroll (2 gold) and every copy; staying at one level with endless gold. Partner: Isolde (3-cost).")
for col in range(1, 7):
    ws.column_dimensions[get_column_letter(col)].width = 24

# ---- D13
ws = wb.create_sheet("D13")
rows = list(csv.reader(open(f"{src}/shop_math_d13.csv")))
heads = ["Test", "Partner", "Partner cost", "Target", "Nights", "3 stars %", "2 stars %", "Median gold spent", "Band", "Pass?"]
for c, h in enumerate(heads):
    ws.cell(1, c + 1, h).font = HEAD
for r, row in enumerate(rows[1:], start=2):
    for c, v in enumerate(row):
        try:
            v = float(v) if "." in v else int(v)
        except ValueError:
            pass
        ws.cell(r, c + 1, v)
    if row[0].startswith("1-cost"):
        ws.cell(r, 10, f'=IF(AND(F{r}>=40,F{r}<=65,H{r}>=30),"pass","check")')
    else:
        ws.cell(r, 10, f'=IF(F{r}<=35,"pass","check")')
ws.cell(len(rows) + 2, 1, "At 2,000 nights the 95% range is about +-2 points. M2b re-runs this with the real B2 bot (it fights, so gold differs).")
for col in range(1, 11):
    ws.column_dimensions[get_column_letter(col)].width = 18
ws.column_dimensions["A"].width = 44

# ---- Gold in a night
ws = wb.create_sheet("Gold")
items = [("Start gold (run 1: no day 1)", 20), ("Night pay", 8), ("Gold per fight", 5), ("Extra per win", 2), ("Win rate (0-1)", 0.8), ("Fights tonight", 6), ("Night survived", 5)]
for r, (k, v) in enumerate(items, start=1):
    ws.cell(r, 1, k)
    ws.cell(r, 2, v).fill = INPUT
ws.cell(9, 1, "Gold in on night 1 (start gold not counted, like D12)").font = HEAD
ws.cell(9, 2, "=B2+B6*(B3+B4*B5)+B7")
ws.cell(10, 1, "Gold to spend on night 1 with start gold").font = HEAD
ws.cell(10, 2, "=B1+B9")
ws.cell(12, 1, "D12 band for night 1: 48-60 gold in (no Treasury).")
ws.column_dimensions["A"].width = 52

wb.save(out)
print("wrote", out)
