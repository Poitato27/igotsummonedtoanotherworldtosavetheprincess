# I Got Summoned to Another World to Save the Princess: Game Design Document

GDD v2.0 · 18 Dec 2026 · working title

This is the one plan for the game. It's written to be read from top to bottom. When a decision changes, the
text below changes with it, so there's never an old version hiding in here. Every number is a starting number:
section 13 lists the test that sets it, and if a test fails we change the number, not the design.

**Kept from before the fresh start:** the unit numbers in [`reference/balance/`](../reference/balance) and the
voice method in [`tools/voice/`](../tools/voice) and [`docs/voice.md`](voice.md). Everything else here is new.

---

## 1. The game in short

You were pulled out of your own world and handed a castle. Castle Greywall sits on the edge of the kingdom of
Aldmere, and Lord Malgrave's army is coming. The king's relief army is ten nights away, so you have to hold
the castle until then.

**Every night**, Malgrave's army attacks in five waves, and you fight them in an autobattler like Teamfight
Tactics: buy units, put them on the board, and build the team that beats tonight's enemies. **Your army stays
with you all run.** You start small, with cheap 1- and 2-cost soldiers, and grow one garrison over ten nights.

**Every day**, you stand on the wall at dawn and plan. You spend gold inside your castle's buildings: a boost
for a hard night, a run-long upgrade, or saving up to upgrade the Keep so stronger units come to your castle.
You can also spend the evening with one of the eight women who fight for you.

**Between runs**, you spend Renown to upgrade your buildings forever. The castle grows from a bare keep into a
full fortress, and every building adds new things to buy during a run.

**The adult layer:** eight heroines fight in your army. Every fight you win together brings you closer, and
closeness opens their stories, from a first talk to a shared night. Their stories are never locked behind
buildings, Renown or difficulty.

### What makes it stand out

- **One army that grows.** Most games like this one reset your team. Here the board you end a night with is
  the board you start the next night with, so every buy is an investment.
- **The day is a real choice.** Gold is one purse for units, boosts and the Keep, and the night ahead decides
  what's worth it. You can see the hard nights coming and plan for them.
- **A castle that grows with you.** You see your progress as new buildings and bigger towers on the castle
  grounds.
- **Stories you want to finish.** The heroines read like real people, in plain, warm English.

---

## 2. Design rules

1. **Choices, not reflexes.** The fun is in gold, placement and traits. Fights play themselves.
2. **One army per run.** Units, stars and places carry over from night to night. Nothing is refunded at night
   end.
3. **One purse.** Gold buys units, rerolls, Keep upgrades and building buys. Every gold spent is gold not
   spent somewhere else.
4. **See it coming.** The run map shows every night's kind from the start. The Watchtower shows more. Hard
   nights are something you plan for, never a surprise that ends your run.
5. **Your castle is your life.** Lost fights cost castle health. At 0 the run is over.
6. **Every run gives progress.** Losing still gives Renown and bond.
7. **Story is a reward for playing, never for winning.** Bond alone opens a heroine's scenes.
8. **Same 20 units every run.** Renown never adds units. It upgrades buildings.
9. **No dead buys.** Every buy has a night where it's the right call, and no buy is right every time.
10. **Solo-dev size.** Units, traits, buildings, buys, enemies, night modifiers and scenes are all data.
    Waves are made by the game, not by hand.
11. **Two new things at most per run** for a new player. The castle teaches one building at a time.
12. **System freeze.** The systems are the ones in this document. A new system needs a cut of the same size.

---

## 3. Words we use

The game always uses the same word for the same thing (see [`WRITING_STYLE.md`](WRITING_STYLE.md)).

| Word | What it means |
|---|---|
| **run** | One try at holding the castle: 10 nights. |
| **night** | Five fights in a row. The 5th is the elite fight (or a boss). |
| **fight** | One wave of enemies against your board. |
| **day** | The time between two nights, on the wall at dawn. You spend gold in your buildings. |
| **unit** | Anyone who fights for you. 20 units, 8 of them heroines. |
| **short name** | The one-word name a unit shows during a run, like Isolde or Kes. |
| **heroine** | One of the 8 units with a full story and hearts. |
| **board** | The hex field where fights happen. Your half is 7 wide and 4 deep. |
| **bench** | 9 slots on the castle wall for units that aren't fighting. |
| **team size** | How many units can stand on your board. |
| **star** | A unit's rank. Three copies make a 2-star, three 2-stars make a 3-star. |
| **trait** | A group units belong to, like Knight or Royal Guard. More on the board gives a bigger bonus. |
| **gold** | The only money during a run. |
| **castle health** | Your life. Lost fights take it down. |
| **Upgrade Keep** | A gold buy during a run that opens the next unit cost in the shop (3, then 4, then 5). |
| **Keep tier** | How far you've upgraded the Keep this run (1 to 4). Resets every run. |
| **building** | A permanent part of your castle. Each sells buys. |
| **night buy** | A buy that lasts tonight only, then rests for some nights. |
| **run buy** | A buy that lasts the rest of the run. It costs more each time you buy it. |
| **Renown** | What you earn by playing runs. It upgrades buildings forever. |
| **castle level** | How big your castle is (1 to 4). Bought with Renown. Opens new buildings. |
| **boon** | A run-long bonus from the Chapel or from beating a boss. |
| **night modifier** | A rule for one night, like Fog or Full moon. |
| **enemy type** | The kind of army that attacks tonight: Raiders, Brutes, Casters or Ambushers. |
| **bond** | How close you are to a unit. |
| **heart** | A step on a heroine's bond bar (5 hearts). Each heart opens a scene. |
| **Hang Out** | Spending an evening with one unit in the Great Hall. |

The between-run upgrade is always "castle level", and the in-run gold buy is always "Upgrade Keep". They
never share a name, so players can't mix them up.

---

## 4. A run from start to end

### Shape of a run

A run is **10 nights of 5 fights**, 50 fights in all, with a day before each night. You win the run by
beating Lord Malgrave at the end of night 10. You lose when castle health reaches 0.

| Night | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Kind | calm | normal | **hard** | normal | **boss** | normal | normal | **hard** | normal | **final boss** |
| Night modifiers | none | 1 | 2 | 1 | boss rule | 1 | 1 | 2 | 1 | boss rule |
| 5th fight | elite | elite | elite | elite | boss | elite | elite | elite | elite | Malgrave |
| Team size | 3 | 4 | 5 | 5 | 6 | 6 | 7 | 7 | 8 | 8 |

Enemies get stronger with every fight (section 5, "Waves"). With no buys, a good player wins about 70% of
normal fights, about half of the elite fights and about 37% of boss fights, so about 33 of 50. Two night buys
lift the final boss to about 55%, which is why boss nights are worth planning for.

The run map (top of the day screen) shows all ten nights from the start: their kind, and the boss on nights 5
and 10. The Watchtower shows the enemy types and night modifiers ahead (section 6).

**How long a run takes:** about 50 fights of roughly a minute each, plus a short day before each night, so
about an hour. The game saves after every action, so you can stop at any time and come back to the same
screen.

### What carries over between nights

Everything: your board, your bench, every unit's stars and place, your gold, castle health, Keep tier, run
buys and boons. Night buys end when the night ends. Nothing is sold or refunded at night end.

### Gold

Gold is the only money in a run. It never carries over to the next run, and it never turns into Renown.

| Source | Gold |
|---|---|
| Start of the run | 10 |
| Dawn pay (start of each day) | 3 + the night number (4 before night 1, 13 before night 10) |
| Every fight | +5 |
| Every fight won | +1 more |
| Winning an elite fight | +3 more |
| Beating a boss | +8 more |
| Selling a unit | everything you paid for it |

A run brings in about 400 gold, 35-44 a night. A good player spends about 55% of it on units, about 20% on
Upgrade Keep and 25-30% on building buys. Units stay the main thing you buy. The purse always shows what
you'll get after the next fight: "Win +6 · Lose +5".

### Upgrade Keep

Every run starts at **Keep tier 1**: the shop only sells 1- and 2-cost units. At the Keep you can buy **Upgrade
Keep**, a run buy that opens the next cost for the rest of the run.

| Keep tier | Opens | Price |
|---|---|---|
| 1 | 1- and 2-cost units | free, at the start |
| 2 | 3-cost units | 15 gold |
| 3 | 4-cost units | 25 gold |
| 4 | 5-cost units | 40 gold |

You buy it in the day, at the Keep on the castle grounds, never during a night. A good player opens 3-costs around night 2,
4-costs around night 4 and 5-costs around night 7. Saving up for the Keep or spending on a boost for
a hard night is the main gold choice of a run. Five of the eight heroines cost 3 or more, so upgrading the Keep
is also how you bring them into your army.

### Castle health

Castle health starts at **60** (+5 for each Walls level). When you lose a fight, the castle takes damage:

`damage = threat of the enemies still alive (+1 from night 6 on), at least 1`

Threat: a normal enemy is 1, an elite is 2 and a boss is 4. Running out of time counts as a loss. Prep always
shows what's at stake: "If you lose: up to 6".

Castle health never heals by itself. The Walls sell Repair in the day (section 6).

| Castle state | Castle health | What you see |
|---|---|---|
| Strong | 75% or more | clean walls |
| Damaged | under 75% | cracks and smoke on the wall |
| Breached | 37% or less | a broken stretch of wall, and the heroines' dawn lines react |

### Renown (earned for the next run)

| Source | Renown |
|---|---|
| Every night survived | 8 |
| Every fight won | 1 |
| Winning the run | 30 |
| The build tutorial | 40 (once) |
| Difficulty bonus | +15% for each difficulty level |

Early runs pay about 50 Renown, and good runs later on pay about 110-140. A lost run keeps all its Renown.

---

## 5. Night: the fights

### The board

Plain and clear, like Teamfight Tactics. The full look is in section 9.

- A hex board, 7 wide and 8 deep: 4 rows for you, 4 for the enemy.
- The camera is tilted about 48° down from the castle side and never moves between prep and fight.
- Your **bench** has 9 slots and sits on the castle wall along the bottom of the screen (10 slots from castle
  level 2).
- Only units stand on the board. One unit per hex.
- During prep the next wave shows as faded "ghost" enemies, so you can place against it.

### Prep (before every fight)

Prep has no timer. You get a **free new shop before every fight**. Then you buy, sell, move units and press
**Start fight**.

- **Shop:** 5 units at a time. **Reroll** costs 2 gold. **Lock** keeps the shop for the next fight and is free.
- **Buy:** a bought unit goes onto the board if there's room, else onto the bench.
- **Sell:** gives back everything you paid. A unit you got for free sells for 0.
- **Combine:** three copies of a unit become one 2-star unit, and three 2-stars become a 3-star. This works on
  the bench and the board. You can always buy the copy that finishes a combine, even with a full bench.
- **Team size:** only that many units fight. Extra units wait on the bench.

**Stars:** health ×1 / ×1.8 / ×3.24, attack and ability power ×1 / ×1.5 / ×2.25.

**Shop odds** (% chance for each unit cost, by Keep tier):

| Keep tier | 1-cost | 2-cost | 3-cost | 4-cost | 5-cost |
|---|---|---|---|---|---|
| 1 | 70 | 30 | 0 | 0 | 0 |
| 2 | 45 | 35 | 20 | 0 | 0 |
| 3 | 30 | 33 | 25 | 12 | 0 |
| 4 | 20 | 27 | 28 | 18 | 7 |

**Copies in the shop:** each unit has a set number of copies shared by the whole shop: 11 / 15 / 12 / 10 / 9
for cost 1 / 2 / 3 / 4 / 5. Units you own are taken out of the pool and go back when sold.

### The units

You fight with the **same 20 units every run**. Their numbers are in
[`reference/balance/units_table.md`](../reference/balance/units_table.md) (the rows marked "in the 20"). By
cost: six 1-cost, five 2-cost, four 3-cost, three 4-cost and two 5-cost.

**One short name per unit.** In fights, the shop, the bench, traits and every in-run screen, a unit only ever
shows its **short name**: one word, easy to spot at a glance. The full name shows only in the full unit card,
talk scenes, the Gallery and the glossary.

| Cost | Short names (heroines in bold), full name after |
|---|---|
| 1 | **Wren** (Wren Halloway), Nell (Nell Cooper), Lira (Lirael Thornwood), Tilly (Ottilie Brand), Tobin (Tobin Reyes), Hilde (Hilde Brask) |
| 2 | **Elodie** (Elodie Marsh), **Kes** (Kestrel Dunmore), Thalia (Thalia Mossvale), Dario (Dario Venn), Magda (Magda Stone) |
| 3 | **Isolde** (Isolde Varn), **Maren** (Maren Ashby), **Greta** (Greta Rook), Agnes (Agnes Thorne) |
| 4 | **Sera** (Seraphine Vale), Zara (Zara Quill), Roland (Sir Roland Ashford) |
| 5 | **Astrid** (Astrid of Eastmarch), Celeste (Celeste Morrow) |

Enemies follow the same rule: "Brannoc", "Vex" and "Malgrave" in fights, full titles only in boss intros.

Names, faces and outfits of the 12 non-heroine units can change with the new art. Their numbers stay. The 8
cut units in the balance table stay in the data, unused.

**How stats are made** (already worked out in the table): base numbers by cost, then a change by role
(Knight, Archer, Mage, Cleric, Melee), then stars, then traits and buys. See
[`reference/balance/README.md`](../reference/balance/README.md).

### Traits

Each unit has two or three traits. Put more units with the same trait on the board, and the trait turns on.
Each different unit counts once (copies don't count twice).

| Trait | Turns on at | What it gives |
|---|---|---|
| Knight | 2 / 4 | Knights get +20 / +45 armor. |
| Archer | 2 / 4 | Each attack gives Archers +5% / +10% attack speed (up to 5 times). |
| Mage | 2 / 4 | Mage abilities hit and heal 20% / 50% harder. |
| Cleric | 2 / 3 | All your units start with a 100 / 220 shield for 6 s. Clerics heal 20% / 40% more. |
| Royal Guard | 2 / 4 | Royal Guard get +15% / +30% health. |
| Order of the Flame | 3 / 5 | Flame units' attacks burn for 20% / 40% of their attack each second, for 3 s. |
| Elven | 2 | Elven units dodge 15% of attacks. |

Only two Elven units are in the 20 (Lirael and Thalia), so Elven has one step at 2. The Armory's **Banner**
buy (section 6) can add a trait to a unit, so bigger trait plans are possible.

Trait checks the data must pass: every trait has at least two units costing 1 or 2 (so Keep tier 1 can turn
it on), and no two traits share more than five units.

### How a fight works

Like Teamfight Tactics, and the same every time for the same seed (section 11).

- Every unit walks to the nearest enemy and attacks it. There's nothing else on the board to hit.
- **Target:** the nearest enemy in range; if there's none, the nearest by steps. Ties go to the shortest
  distance, then the lowest id.
- **Moving:** the shortest path on the hex grid, with a fixed neighbor order (E, NE, NW, W, SW, SE). If the
  next hex is taken, the unit waits a tick; after 10 ticks of waiting it steps around.
- **Mana:** +10 per attack, +5 when hit (at most once every half second). A full mana bar casts the ability.
- **Clock:** 20 ticks a second. A fight lasts at most 35 s (45 s with a boss). From 25 s on, every hit deals
  +50% ("Final rush"), so fights always end.
- The fight ends when one side has no units left. Time out is a loss. If both sides fall on the same tick, it's
  a win.
- Crits deal ×1.5. Dodge and crit chance are capped at 80%.
- **Speed:** ×1, ×2 or ×0.5. From run 2 you can skip a fight to its result.

### Fight result

A win shows for 2 s, a loss for 3.5 s, then the game moves on (or waits for a press, as a setting).

- WIN or LOSS, the gold you earned, castle damage on a loss, and bond over each unit that earned it.
- **The why line.** One plain sentence about what happened, in the first heroine's voice if one is on the
  board. On a loss it names something you can change: "Their Ambushers jumped your archers.", "Your front line
  was too thin.", "The Knight trait needed 1 more unit." On a win it names the star: "Maren did 38% of your
  damage."
- **Tally:** one press opens a sheet with each unit's damage dealt, damage taken and bond gained.

### Enemy types

Each night has one enemy type (bosses bring their own army). Each type has one rule, and each one is the
reason to pick a different Camp order (section 6).

| Enemy type | Rule | Best answer |
|---|---|---|
| **Raiders** | Many fast fighters: +20% attack speed, and +20% damage for the first 5 s. | Shield wall (armor for your front row) |
| **Brutes** | Fewer, bigger fighters: +25% health, −10% attack speed. | Drill (more attack) |
| **Casters** | Strong spells: abilities deal +25% damage, and they start with 20 mana. | Feast (more health) |
| **Ambushers** | At the start of a fight they jump next to your back-row units and attack them first. | Place your back line well, Holy water |

Every enemy type has a melee body and a ranged body for each cost (1 to 5), built from the same cost tables
as your units. Waves are about 60% melee and 40% ranged (Ambushers 40 / 60).

**Elites:** the 5th fight of every normal night is the **elite fight**. Its strongest enemy is an elite: one
star higher than its budget buys (max 3-star), with a "!" mark, and tonight's enemy type rule counts double.

### Night modifiers

From night 2 on, each normal night has one night modifier, and hard nights (3 and 8) have two. Boss nights
have none: the boss's rule is the twist. Some modifiers help you, so a night modifier is something to use, not
only something to survive.

| Modifier | Rule | Helps or hurts |
|---|---|---|
| Fog | All ranged units (both sides) have 1 less range. | mixed |
| Rain | Burns deal half damage. | hurts Flame |
| Full moon | Enemies attack 10% faster. | hurts |
| Frost | All abilities cost 10 more mana. | hurts |
| Siege ladders | Every fight has one more enemy. | hurts |
| Clear sky | Your Archers have 1 more range. | helps |
| Holy night | Your Clerics heal 25% more. | helps |
| Payday | +2 gold for every fight you win tonight. | helps |

Hard nights roll two that hurt. A normal night rolls one from the whole list. Night 2 never rolls Siege
ladders.

### Bosses

| Night | Boss | Rule |
|---|---|---|
| 5 | **Brannoc the Ram** or **Vex the Night Hunter** (random) | Brannoc charges at the start, pushes your front row back one hex and stuns it for 1 s. Vex vanishes every 6 s and comes back behind your lowest-health back-row unit. |
| 10 | **Lord Malgrave** | At half health he calls two elite guards and gets a shield of 20% of his max health. |

A boss uses 40% of the fight's budget and leads a wave of his own soldiers. Lord Malgrave says a voiced line
before each boss fight. Beating the night 5 boss gives a pick of 1 of 3 boons.

**The final boss can be retried once.** If you lose to Malgrave and the castle still stands, you take the
damage, get +10 gold and a new prep, and fight him again. Difficulty level 5 turns the retry off.

### Waves

Waves are made by the game from the night's seed, never by hand, and the ghost preview always matches the
real fight.

Each fight has a **budget** in unit gold (a 1-star unit is worth its cost, a 2-star 3× its cost, a 3-star 9×
its cost). The fight number counts through the whole run, from 1 to 50:

`budget = 4 + 1.6 × fight number`

- Elite fights get ×1.15 and boss fights ×1.25.
- Nights 1 and 2 are softer: ×0.85.
- The budget table is made from the data and checked by CI, so the doc and the game never disagree.

Max enemies in a fight = team size + 2. Budget left over makes enemies stronger (more stars), not more
numerous. Melee enemies stand in the two enemy rows nearest you, ranged in the back two, and the most
expensive ones stand in the middle.

---

## 6. Day: the castle

### The day screen: dawn on the wall

The day opens on the castle wall at dawn. You look out over the same field the fight happened on, with last
night's damage still there, and tonight's enemy banners waiting in the tree line. Everything you do every day
is on this screen:

- **The run map** across the top: ten night shields, the night you're on, the bosses on nights 5 and 10, and
  whatever the Watchtower has scouted.
- **Tonight:** enemy type and night modifiers (if scouted), team size, and the ghost of the first wave (with
  Spy).
- **Your gold, castle health and Keep tier.**
- **Hang Out:** the heroines, with their bond bars.
- **Castle grounds:** a button that drops the camera into the castle grounds (about 0.6 s), where every
  building sits. Click a building to see what it sells. "Back to the wall" takes you up again.
- **Start night.**

The castle grounds use the same screen between runs, where you spend Renown instead of gold. The day screen
look is in section 9.

### Buildings

Every building is **permanent**. You build it once with Renown between runs and keep it forever. Only the
Keep and the three tutorial buildings (Barracks, Bank, Training Field) are free. Every other building costs
Renown to build, and higher levels cost Renown too. During a run, gold is spent only on units, on Keep
upgrades and on buys inside your buildings. There's no limit on how many buys you make in a day; gold is the limit.

There are two kinds of buy:

- **Night buys** (a moon icon) last tonight only. Then they rest: 1 night for small buys, 3 nights for big
  ones. The button says "Ready in 2 nights".
- **Run buys** (a banner icon) last the rest of the run. Each one costs more the next time you buy it, and
  the next price is on the tag.

**Stacking:** on the same night, your 3rd, 4th and 5th power buy cost +5, +10 and +15 gold more. Upgrade
Keep, Spy, Trader and Loan don't count as power buys. You can still go all in on a boss, but it costs you.

**Camp orders:** Feast, Drill and Shield wall are three versions of one order. You can give one Camp order a
night, and they share one rest of 1 night. Each one is best against one enemy type, so scouting tells you
which to pick.

### The 11 buildings

Each building below says how you get it, what it does for you on its own, and what you can buy there during a
run. "Level 2" and "level 3" are upgrades you pay for with Renown between runs.

**Keep** (free, you start with it)

The Keep is the heart of your castle. This is where you buy **Upgrade Keep** (section 4) to bring stronger
units to your castle.

You can also **Hire** a unit here when the shop isn't giving you what you need. You see three units and pick
one, and it joins your bench straight away. One of the three is always a copy of a unit you already have, so
Hire is a good way to finish a 2-star. You only see units of the costs you've opened with Upgrade Keep. A hire
costs the unit's price plus 4 gold, and each hire after that costs 2 gold more. You can hire once a night.
From castle level 3 you see four units instead of three.

**Barracks** (free, built in the tutorial)

Every night a free guard joins your bench. At level 1 it's a random 1-cost unit, at level 2 it's a copy of a
1- or 2-cost unit you already own, and at level 3 you pick one of three. If your bench is full, you get 2 gold
instead. From night 5 on, the level 1 guard is always 2 gold, because a random 1-cost unit doesn't help much
by then.

**Muster** makes the units of one trait you pick show up 50% more often in your shop for the rest of the run.
It costs 8 gold, then 12, then 16, and you can buy it three times a run.

**Bank** (free, built in the tutorial)

The Bank is where you trade gold now for more gold later.

- **Savings** gives you 2 extra gold at the start of every night for the rest of the run. It costs 10 gold,
  then 15, then 20. You can have one at level 1, two at level 2 and three at level 3.
- **Interest** gives you 1 extra gold for every 10 gold you still have at the start of a night, up to 3 extra.
  It costs 10 gold, once a run. It rewards players who like to save.
- **Loan** (level 3) gives you 15 gold right now, and you pay back 20 at the next dawn. It's free to take, but
  you can only take one every three nights, and never on night 10.

**Training Field** (free, built in the tutorial)

**Drill** makes your whole team hit harder tonight: +6% attack at level 1, +8% at level 2 and +10% at
level 3. It costs 8 gold. It's one of the three Camp orders, so it's best against Brutes.

**Train recruit** (level 2) turns one of your 1-star units into a 2-star unit right away. The price is 4 times
the unit's cost plus 6 gold (10 gold for a 1-cost unit), and each one after that costs 3 gold more. Once a
night.

**Walls** (20 Renown to build)

Every level of the Walls gives your castle 5 more health.

**Repair** gives back 5 castle health. It costs 6 gold, and 2 gold more each time you repair in the same run.

**Boiling oil** (level 2) gives every enemy 8% less health tonight. It costs 10 gold and then rests for
3 nights.

**Great Hall** (20 Renown to build)

This is where you spend time with your units.

**Hang Out** lets you spend the evening with one unit, which gives +6 bond (section 8). It costs 3 gold, and a
second Hang Out on the same day costs 5. You can hang out with each unit once a day. At level 2 your first
Hang Out each day is free. At level 3 a dinner in the Hall plays once a run, with everyone at the table.

**Champion** (level 2) makes one heroine your champion for the rest of the run. She gets 15% more health and
attack, and +1 bond for every night she fights. It costs 15 gold, once a run.

**Kitchens** (30 Renown to build, from castle level 2)

**Feast** gives your whole team more health tonight: +6% at level 1, +8% at level 2 and +10% at level 3. It
costs 8 gold. It's a Camp order, best against Casters.

**Armory** (30 Renown to build, from castle level 2)

**Shield wall** gives the units in your front row more armor tonight: +6 at level 1, +9 at level 2 and +12 at
level 3. It costs 8 gold. It's a Camp order, best against Raiders.

**Banner** (level 2) gives one of your units a trait you pick, for the rest of the run. That's how you reach a
bigger trait bonus without the right unit. It costs 20 gold, then 30, and you can buy it twice a run.

**Watchtower** (30 Renown to build, from castle level 2)

The Watchtower shows you the enemy type and night modifiers of the next 2 nights. At level 2 you see 4 nights
ahead, and at level 3 the whole run.

**Spy** shows you tonight's first wave before you place your units. It costs 4 gold and rests for 1 night.

**Chapel** (30 Renown to build, from castle level 2)

**Blessing** gives you a boon for the rest of the run (see below). At level 1 the boon is random, at level 2
you pick one of two, and at level 3 one of three. It costs 10 gold, then 20, then 30.

**Holy water** (level 2) gives every unit a shield worth 8% of its max health at the start of each fight
tonight. It costs 8 gold and rests for 3 nights.

**War Room** (50 Renown to build, from castle level 3)

**Battle plan** lets one more unit fight on your board tonight. It costs 15 gold and rests for 3 nights.

**Gatehouse** (40 Renown to build, from castle level 3)

- **Open the gate** makes 4- and 5-cost units show up more often in tonight's shops (4-cost +4%, 5-cost +2%,
  with fewer 1-cost units). It costs 10 gold and rests for 2 nights.
- **Trader** gives you 3 free rerolls tonight. It costs 4 gold and rests for 1 night.

Without scouting, the run map still shows which nights are hard and which have a boss. The Watchtower turns
"night 8 is hard" into "night 8 is Casters with Frost", which tells you to save Feast for it.

### Boons

Boons are small run-long bonuses from the Chapel's Blessing and from the night 5 boss. The pool starts with
12, all built from shared effects, for example: "Your Knights start with 20 mana", "+1 gold for every fight
you lose", "Your 1-cost units get +10% health", "Your first unit to fall each fight comes back with 30%
health once". A boon never repeats in the same run.

### Castle levels (between runs)

| Castle level | Renown | Also needs | Opens |
|---|---|---|---|
| 1 | free | build tutorial | Keep, Barracks, Bank and Training Field for free; Walls and Great Hall can be built |
| 2 | 60 | reach night 4 once, or play 4 runs | Kitchens, Armory, Watchtower and Chapel can be built; +1 bench slot |
| 3 | 150 | reach night 7 once, or play 8 runs | War Room and Gatehouse can be built; Hire shows 4 units |
| 4 | 250 | win a run on Normal | difficulty levels 2-5 |

Building a new building costs 20-50 Renown (the table above). Levels 2 and 3 cost 40-60 and 90-130 Renown
(Great Hall 30 / 70, Gatehouse 70 / 150, War Room 90 / 180). The full castle costs about 2,540 Renown and fills
up around run 21. If that feels slow in
playtests, we lower level 3 prices by 20% first.

### Difficulty

Your first win on Normal opens difficulty 1. Levels 2-5 need castle level 4, and each opens by beating the one
below. Each level adds one clear rule, and most of its extra strength lands on nights 6-10:

| Level | Rule |
|---|---|
| 1 | Enemies +5% stronger. |
| 2 | Night buys rest 1 night longer. |
| 3 | Rerolls cost 3 gold. |
| 4 | Enemies +5% stronger again, and the hard nights get a third modifier. |
| 5 | No retry against Malgrave, and castle health starts 10 lower. |

Each level gives +15% Renown. Difficulty never locks story, and story never needs difficulty.

**Story mode** (a setting, any time): enemies 20% weaker and +20 castle health. It gives the same Renown and
bond, and it's for players who mainly want the heroines' stories.

---

## 7. A new player's first hour

1. **Tutorial run: 6 fights, one night.** Only units and fights. Isolde, the knight-commander, joins
   you for free at the start, and the shop sells only 1- and 2-cost units. Each fight teaches one thing: buy
   and place, the bench, a trait turning on, combining to 2-star, reroll, and a small elite fight. Isolde's
   first scene (Heart 1) plays at the end.
2. **Run end screen.** It shows Renown earned and what it's for.
3. **The castle grounds.** You see a bare keep and empty ground.
4. **Build tutorial.** You build the Barracks, the Bank and the Training Field for free. The Barracks gives
   the free guard, the Bank teaches run buys (Savings), and the Training Field teaches night buys and rest
   (Drill). The tutorial pays 40 Renown, enough to build the Walls and the Great Hall, or one level 2.
5. **Run 1, the real game.** About four buys are open, and each shows one short tip the first time it matters.
6. **After that,** each visit to the castle adds one new thing you can build or upgrade: the Walls and the
   Great Hall first, then the castle level 2 buildings.

**Tips** show one at a time on the real screen. The thing they're about is lit, the rest dims, and one
friendly sentence explains it: "Drag a unit onto the board to put it in the fight." Every tip goes to a Tips
page you can read again.

---

## 8. The heroines and their stories

### Who you are

You're the castle's lord. You have no name and no fixed face, so any player can step in. You came from far
away and took the job, and nobody makes a big deal of it. There is no princess: the title is a working title.
Every bond grows from fighting side by side and spending time together, never from rescue, debt or ownership.

### The eight heroines

All are adults, with stated ages of 24 or older and adult bodies and faces. Their looks will change with the
new art; their names and who they are stay.

| Heroine | Age | Who she is | Cost | Traits |
|---|---|---|---|---|
| **Isolde** (Isolde Varn), Knight-Commander | 31 | Stern, dutiful leader. She holds the front line and expects you to hold it too. | 3 | Royal Guard, Knight, Cleric |
| **Maren** (Maren Ashby), Court Mage | 27 | Sharp-tongued bookworm. Fire spells, old books. | 3 | Order of the Flame, Mage, Cleric |
| **Greta** (Greta Rook), Mercenary Captain | 33 | Gruff, money-minded veteran who hides a soft heart. | 3 | Royal Guard, Archer, Knight |
| **Elodie** (Elodie Marsh), Royal Physician | 31 | Calm carer who gets bossy about your health. | 2 | Royal Guard, Mage, Cleric |
| **Sera** (Seraphine Vale), Flame Spellblade | 27 | Cocky show-off duelist who hates to lose. | 4 | Order of the Flame, Knight, Mage |
| **Wren** (Wren Halloway), Gate Warden | 29 | Shy, quiet and loyal; she speaks up only when it counts. | 1 | Royal Guard, Mage, Archer |
| **Kes** (Kestrel Dunmore), Wildfire Scout | 24 | Teasing free spirit who hates walls and loves the woods. | 2 | Order of the Flame, Archer, Mage |
| **Astrid** (Astrid of Eastmarch), Winter Duchess | 34 | Cool, proud noble who slowly lets her guard down. | 5 | Royal Guard, Knight, Mage |

All of them chose to be here. Each has a house color that shows on her bond bar and her talk screens.

### Bond

Every unit has a bond bar, saved on your profile and never lost.

- **+1 bond** for every fight you win with the unit on the board when the fight starts. Copies don't add more.
- **Hang Out** in the Great Hall: **+6 bond**.
- **Champion** (Great Hall): +1 bond for each night she fights.
- At most **40 bond per unit per run**, from all sources. The bar then says "Full for this run".

| | Heroine (8) | Other unit (12) |
|---|---|---|
| Bar | 100 points, 5 hearts of 20 | 20 points, 2 steps of 10 |
| Each step | a heart: a short talk, then her scene | a short chat (about 40 words) |
| Time to fill | 3-4 runs where she fights often | 1-2 runs |

**Bond alone opens every heart.** No building, Renown, difficulty or win is needed. A heroine you don't own in
a run doesn't gain bond from fights, but Hang Out still works with her, so a heroine who costs 4 or 5 is never
out of reach.

### Hearts and scenes

| Heart | Scene |
|---|---|
| 1 | A real talk: who she is when she's not on duty. Safe for work. |
| 2 | Closer: a first kiss. Safe for work. |
| 3 | The first night together. A safe-for-work setup, then `[ADULT SCENE: her, first night]`. |
| 4 | Her biggest worry comes to a head, and she chooses to stay. Setup, then `[ADULT SCENE: her, after the worry]`. |
| 5 | She swears her shield to you. Setup, then `[ADULT SCENE: her, the oath]`. Opens her portrait in the Gallery's hall. |

- A heart earned during a night plays at the next dawn, before the day screen. Never between fights.
- At most one heart scene plays by itself each dawn. Others wait in the Gallery with a "new" mark.
- A heart earned on night 10 or in a lost run plays on the run end screen.
- Every scene can be skipped and replayed from the **Gallery**. You never lose a scene.
- Each heart opens with a short talk where you pick one of two replies. Both are fine; there's no wrong answer.

### Talk scenes and lines

- **Talk scenes** show the heroine as a painted portrait that moves a little: blinks, a few expressions and
  her mouth matched to her voice (section 9).
- **Dawn line:** at each dawn one heroine on your board says a short line. It reacts to last night when
  something stood out (the castle is Breached, you lost no fight, you lost a lot of castle health).
- **Fight barks:** short lines when she casts for the first time in a fight or when the team wins the elite
  fight. Never more than one per fight.
- **Voiced lines:** dawn lines, heart-reached lines and run end lines for each heroine, and Lord Malgrave's boss
  lines. Talk scenes are text. Subtitles are always on.

### Two layers

- **The base game is safe for work:** bonds, chats, and scenes that are talk, a kiss, or fade to black.
- **The adult content pack** is separate. The game finds it on start, and a setting turns it on or off.

### Content rules (for all writing, art and events)

- Every character is an adult, stated in the data and clear in the art. Nothing that looks or reads as a minor.
- Every scene shows clear, sober, enthusiastic consent.
- Bond never comes from captivity, debt, rescue, ownership or magic.
- Never: incest or step-family, non-consent or pressure, slaves, prisoners or spoils of war, mind control,
  monsters, real people, or sex mixed with violence.
- No explicit sex writing in this project: each adult moment is a placeholder `[ADULT SCENE: who, context]`
  that Jorn fills in himself.

---

## 9. Look and sound

### The fight board

Settled on 18 Dec 2026. Full spec: `fight_board/fight_board_look.md` in the project files; picked picture
`fight_board/paint3/G_yard_paint_22.jpg`.

- **A plain working game board**, not a real place in the castle. Nothing stands on it except units.
- **Surface:** trampled grass with patches of packed earth and a few small stones, in a low grey stone border.
  The enemy half is a little darker, with a thin line across the middle.
- **Light:** dusk. Warm evening light, with a torch at each corner of the board.
- **Bottom edge:** a grey castle wall with merlons across the whole width. The bench sits on the wall walk.
  There's no gate.
- **Around the board:** a plain dark background.
- **Drawn by the game, never painted:** the ring under each unit (blue for yours, red for enemies), health
  bars, mana bars and star marks.

### Units

Units are painted 2D figures, seen from above at the board camera's angle, full figure, about 120 px tall.

- **How they're made:** a simple 3D body in Blender is posed by script and rendered from the fight camera as a
  hidden guide. AI paint then paints over it with the character's look, and the background is cut away. This
  keeps proportions, poses and the camera angle the same for every unit. The 3D is never shown in the game.
- **Proportions:** a bit chunky so they read at small size: about 6 heads tall, weapons 1.3-1.5× real size.
  Each weapon is its own piece so it can swing.
- **Animation:** a few painted poses per unit (idle, attack, cast, hit, fall) with soft motion between them,
  plus game "juice": squash on hits, flashes, small shakes and dust.
- **Spells:** one shared library of painted spell effects (fire, frost, light, arrows, shields), each with its
  own light. At most 3 big effects on screen at once.
- The method is tested first on one unit casting one spell, compared side by side with plain 2D, before the
  other units are made.

### The day screens

Picked on 18 Dec 2026 (mocks in `day_screen/` in the project files).

- **Dawn on the wall (home):** the same place as the fight, seen by day from the wall walk: the field below
  with last night's ladders and scars, the castle grounds to the side, tonight's enemy banners in the tree
  line. The mood changes with the castle state and the night ahead (clear, rain, smoke, breach).
- **Castle grounds:** a bigger view of the castle yard where every building stands. Locked buildings show as
  empty ground with a marker, so you can see the castle grow.
- **The castle is a Blender kit** (see [`castle-kit.md`](castle-kit.md)): every wall, tower and building is a
  piece on a grid, rendered from the day screen camera and then painted. The kit also writes a screen map, so
  every painted building is clickable in the right place. A new building later needs only its own piece.

### UI look

Medieval look, modern words. Dark stone and wood frames, parchment cards, warm torch-gold highlights for what
you can press, and the dusk colors of the board. Each trait has one flat color and a simple shield icon, used
the same way everywhere. A look study with several directions comes before the real UI art, and the pick
goes into a style guide next to this document.

UI rules that hold for any look:

- **Info like the best games in the genre:** traits in a column on the left, the shop and gold along the bottom,
  the unit card on the right only when you point at a unit. Short card first, full text one press away.
- Text you make choices with (gold, prices, odds, trait counts, castle health) is at least 20 px at
  1280 × 800. Names and flavor text can be 16 px.
- Every price shows as a number with a coin icon. Every action that costs something shows its result before
  you press it ("23 → 21 gold", "Knight 3 → 4").
- Buttons are one to three words, verb first: "Start night", "Upgrade Keep", "Hang out".

### Sound and voice

- **Voices:** made locally with Qwen3-TTS by the kept method A: a lively reference clip for each speaker, and
  every line cloned from it. How-to and rules: [`docs/voice.md`](voice.md). The 9 designed voices are in
  `tools/voice/voices.json`. No voice is ever cloned from a real person.
- **Lip sync:** Rhubarb mouth shapes on the talk portraits, with small, closed-looking mouths and thin simple
  lines. No big open mouths.
- **Music:** one day theme and one night theme with a calm and a tense layer, plus a boss theme and short
  stings for wins, losses and hearts.
- **Ambience:** wind and birds at dawn, torches and distant drums at night.

---

## 10. Controls, settings and saving

**Controller first, mouse and keyboard second.** Every action is a named input action, and the button map is
the same on every screen.

| Button | Prep | Fight | Day | Talk scenes |
|---|---|---|---|---|
| D-pad / stick | move the cursor | look at units | move between places | pick a reply |
| A | buy / pick up / place | | open / buy | next line |
| B | back / put back | | back | leave |
| X | reroll | | | auto |
| Y | lock shop (tap), sell (hold) | | | skip (hold) |
| L1 / R1 | jump between shop, bench and board | | switch tabs | log |
| hold R2 | Start fight | skip to result (from run 2) | Start night | |
| tap R2 | | fight speed | | |
| View | traits panel | traits panel | traits panel | |
| Start | pause menu | pause | pause menu | pause menu |

Mouse: click to buy, pick up and place; drag to move; right-click to go back. Keys: R reroll, E lock, hold S
sell, Space start fight or night, Esc pause.

**Settings:** text size, how long text stays up, fight speed default, hold times (or press twice instead),
color-blind rings (yours get a shape as well as a color), reduced motion, music, voice and sound volume,
fullscreen and resolution, Story mode, and the adult content toggle. Subtitles are always on.

**Saving:** the game saves after every buy, sell, move and day action. Quitting, a crash or a sleep goes back
to the same screen with the same shop. A fight in progress replays from its start with the same board, and the
same seed gives the same result.

---

## 11. Tech

- **Engine:** Godot 4.x, GDScript with static typing everywhere (`var hp: int`, typed arrays, `class_name`).
- **Data first:** units, traits, buys, buildings, boons, enemy types, night modifiers, bosses, difficulty
  levels, heroines, scenes and lines are Resource (`.tres`) files, never hard-coded. Text lives in string
  tables, so every word on screen can be checked against the writing style.
- **The fight sim is separate from the screen.** It runs on a fixed tick (20 a second) with a seeded random
  number generator and whole-number math (per mille, like the balance data), so it gives the same result on
  every PC. It can run headless, without drawing anything.
- **Same seed, same result:** every fight logs a replay hash. CI replays stored fights and fails if a hash
  changes without a balance change.
- **Bots:** three bots play whole runs headless: a simple one (buys the strongest unit it can), a good one
  (plays traits, saves for the Keep, uses Camp orders by enemy type) and a greedy one (Bank first). They run
  thousands of runs for the balance tests in section 13.
- **One source of truth:** the game data is the source of every number. A CI check fails if a number in the
  marked tables of this document differs from the data.

```
res://
  data/        units, traits, buildings, buys, boons, enemies, bosses, night_modifiers,
               difficulty, heroines, scenes, lines, economy (.tres)
  sim/         fight sim, wave maker, run sim, bots (no Node or scene code)
  game/        run state, shop, board, day, castle, save
  ui/          screens and widgets
  art/         painted units, board, day screens, UI
  audio/       voice, music, sound
tools/         voice, castle kit, unit painting, balance sims, data checks
```

---

## 12. Making the content

- **Writing:** stories first, lines second. For each heroine: a story sheet (who she is, what she wants, what
  she's afraid of), then a five-heart arc, then the scenes, and only then the short lines cut from the scenes.
  Every piece follows [`WRITING_STYLE.md`](WRITING_STYLE.md): B2 words at most, normal English that flows,
  contractions, and a pause on its own line only when it's a real pause. Each heroine has to sound like
  herself: swap her name for another's, and if nothing feels wrong, it gets rewritten.
- **Writing checks:** a script checks word level, sentence length runs, banned phrases and game terms, then a
  read-aloud pass and a pass per heroine voice.
- **Voices:** written lines go into `tools/voice/lines.csv`, and `bake.py` makes 4 takes per line and keeps the
  best one that passes the word check and the pitch check.
- **Unit art:** the 3D-guided paint pipeline (section 9), one character reference per unit, one pose check per
  pose.
- **Castle art:** the Blender castle kit, rendered from the day screen cameras and painted.
- **All pipelines live in the repo** with a how-to doc, so a person can run them without Claude.

---

## 13. Balance tests

Each test runs headless with the bots, on fresh seeds. A test that fails changes a number, not the design.

| Test | Setup | Pass band |
|---|---|---|
| Base game | good bot, Normal, castle level 1, no building levels, 2,000 runs | 45-55% run wins |
| Full castle | good bot, Normal, every building at level 3 | 70-80% run wins |
| Hardest | good bot, difficulty 5, full castle | 15-25% run wins |
| Simple bot | simple bot, Normal, castle level 1 | 15-30% run wins |
| Gold split | good bot, full castle | units about 55%, Upgrade Keep about 20%, building buys 25-35% of run gold |
| No solved opening | greedy (Bank first) vs good bot | within 5 points of each other |
| Fight wins | good bot, no buys | about 70% of normal fights, 50% of elites, 37% of bosses |
| Boss nights | good bot, two night buys on the final boss | about 55% boss wins |
| Full stack | every power buy on one night, full castle | no more than ×1.6 team power |
| Keep timing | good bot | 3-costs open around night 2, 4-costs around night 4, 5-costs around night 7 |
| Every buy used | good bot, full castle | every buy is bought in 10-80% of runs |
| Camp orders follow scouting | good bot with the Watchtower | the matching order is picked on at least 60% of nights |
| Barracks guard | good bot, night 1 | the free guard adds no more than 8 points of fight win rate |
| Heroines | each heroine forced into the army | run wins within ±5 points of the middle heroine |
| Run length | good bot | median run of 50 fights at ×1 speed under 75 min |
| Bond | good bot, a heroine on the board most nights | 30-40 bond a run |

---

## 14. Build order

An ordered list. Each step is done when its check passes. There are no dates.

| Step | What | Done when |
|---|---|---|
| 1 | **Data and fight sim.** The 20 units and 7 traits from `reference/balance/` as `.tres` files; the headless fight sim; replay hashes in CI. | The sim gives the same fight results as the old balance data on 100 stored fights, and CI checks the hashes. |
| 2 | **One night, grey boxes.** Board, bench, shop, combine, sell, reroll, lock, team size, Upgrade Keep, 5 fights with generated waves, fight result. Controller and mouse. | You can play night 1 to the end with a controller only. |
| 3 | **The whole run.** 10 nights, enemy types, night modifiers, elites, bosses, castle health, a plain day screen with the 11 buildings and their buys, run end, Renown, saving. | The bots play 2,000 runs and the base game test (section 13) passes. |
| 4 | **The castle.** Castle grounds screen, castle levels, building levels with Renown, difficulty levels, Story mode. | Every balance test in section 13 passes. |
| 5 | **Look slice.** The painted board, 3 painted units with poses and one spell, the dawn-on-the-wall screen, the castle grounds from the kit, the picked UI look. | Jorn signs off on screenshots of prep, fight and day. |
| 6 | **Tutorial.** The tutorial run and the build tutorial, with tips. | A new player gets from the title to run 1 without help (checked with outside testers). |
| 7 | **First playtest build.** Windows `.exe` with the look slice and the tutorial. | Jorn plays it. (No build goes to him before step 5 and step 6 are done: real board art, themed UI and a tutorial.) |
| 8 | **Heroines.** Bond, hearts, Gallery, talk scenes, Hang Out, Champion. Stories for all 8, written stories first; voices baked. | Every heroine has 5 hearts written and checked, and the heroine test passes. |
| 9 | **All art and sound.** 20 units, 4 enemy types with melee and ranged bodies, 3 bosses, every building, spell library, music and ambience. | No stand-in art or sound is left in a full run. |
| 10 | **1.0.** Settings, the adult content pack loader, polish, last balance pass, Windows build. | Every test in section 13 passes and Jorn plays a full run start to end. |

Builds for Jorn: at most one a day unless he asks.

---

## 15. After 1.0

Ideas that stay out of 1.0 so the core can prove itself first: Barricade (put two blocks on the board for a
night), risk buys (Wager at the Bank, Dare at the Watchtower), a +1 team size run buy, a third Elven unit,
more enemy types and bosses, and a weekly seeded run.
