import csv
rows=[]
for name,label in [("d44_easy","Easy"),("d44_l0_nounlocks","Normal, 18 starters only"),("d44_l0_t6","Normal, 6 traits a night"),("d44_l0","Normal"),("d44_l1","Level 1"),("d44_l2","Level 2"),("d44_l3","Level 3"),("d44_l4","Level 4"),("d44_l5","Level 5")]:
    try: d=list(csv.DictReader(open(f"docs/m5/data/{name}.csv")))
    except FileNotFoundError: continue
    n=len(d); w=sum(int(r["won_run"]) for r in d)
    fw=sum(int(r["fights_won"]) for r in d); fl=sum(int(r["fights_lost"]) for r in d)
    bb=sum(int(r["bosses_beaten"]) for r in d); bf=sum(int(r["bosses_fought"]) for r in d)
    nights=sum(int(r["nights"]) for r in d)/n
    print(f"| {label} | {n} | {100*w/n:.1f}% | {100*fw/max(1,fw+fl):.1f}% | {100*bb/max(1,bf):.1f}% | {nights:.2f} |")
