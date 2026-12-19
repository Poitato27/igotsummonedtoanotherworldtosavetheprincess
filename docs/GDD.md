# I Got Summoned to Another World to Save the Princess: Game Design Document

GDD v2.3 · 18 Dec 2026 · working title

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
closeness opens their stories, from a first talk to a shared night. When a heart is ready, you see it play by
spending an evening with her.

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
7. **Story is a reward for playing, never for winning.** Bond opens a heroine's hearts, and a Hang Out plays
   them. Difficulty never locks story.
8. **Same units every run** (20 in the MVP, 33 in 1.0). Renown never adds units. It upgrades buildings.
9. **No dead buys.** Every buy has a night where it's the right call, and no buy is right every time.
10. **Solo-dev size.** Units, traits, buildings, buys, enemies, night modifiers and scenes are all data.
    Waves are made by the game, not by hand.
11. **Two new things at most per run** for a new player. The tutorial opens six buys, and after that the castle
    levels and Renown prices open new buildings one or two at a time. A building's first visit shows one tip.
12. **System freeze.** The systems are the ones in this document. A new system needs a cut of the same size.

---

## 3. Words we use

The game always uses the same word for the same thing (see [`WRITING_STYLE.md`](WRITING_STYLE.md)).

| Word | What it means |
|---|---|
| **run** | One try at holding the castle: 10 nights. |
| **night** | Five fights in a row (three on night 0). The last one is the elite fight (or a boss). |
| **fight** | One wave of enemies against your board. |
| **day** | The time between two nights, on the wall at dawn. You spend gold in your buildings. |
| **unit** | Anyone who fights for you. 20 units, 8 of them heroines. |
| **short name** | The one-word name a unit shows during a run, like Isolde or Kes. |
| **heroine** | One of the 8 units with a full story and hearts. |
| **board** | The hex field where fights happen. Your half is 7 wide and 4 deep. |
| **front row** / **back row** | The rows of your half nearest to and furthest from the enemy. Never "front line" or "back line". |
| **reroll** | Paying 2 gold for 5 new units in the shop. |
| **bench** | 9 slots on the castle wall for units that aren't fighting. |
| **team size** | How many units can stand on your board. |
| **star** | A unit's rank. Three copies make a 2-star, three 2-stars make a 3-star. |
| **trait** | A group units belong to, like Knight or Royal Guard. More on the board gives a bigger bonus. |
| **role** | Where a unit stands and how she fights: Front, Fighter, Sneak, Shooter, Caster or Healer. Shown on her sheet. Role words are never trait names. |
| **gold** | The only money during a run. |
| **castle health** | Your life. Lost fights take it down. |
| **Upgrade Keep** | A gold buy during a run that opens the next unit cost in the shop (3, then 4, then 5). |
| **Keep tier** | How far you've upgraded the Keep this run (1 to 4). Resets every run. |
| **building** | A permanent part of your castle. Each sells buys. |
| **power buy** | A building buy that makes your army stronger in fights (the list is in section 6). Your 3rd, 4th and 5th on the same day cost extra. |
| **Camp order** | Feast, Drill or Shield wall: one a night, each best against one enemy type. |
| **night buy** | A buy that lasts tonight only, then rests for some nights. |
| **run buy** | A buy that lasts the rest of the run. It costs more each time you buy it. |
| **Renown** | What you earn by playing runs. It upgrades buildings forever. |
| **castle level** | How big your castle is (1 to 4). Bought with Renown. Opens new buildings. |
| **boon** | A run-long bonus from the Chapel or from beating a boss. A **small boon** is a weaker one, picked after nights 2 and 7. |
| **Final stand** | A second and last fight against Malgrave if you lose the first one and the castle still stands. |
| **elite** | A tougher enemy with a "!" mark. The 5th fight of a night has one. |
| **gear** | A piece of kit, like a Brute's chain, that an elite wears on nights 1, 3, 4, 6 and 8. Beat him and one of your units can wear it. Spare pieces wait in the **gear chest**. |
| **night modifier** | A rule for one night, like Fog or Full moon. |
| **enemy type** | The kind of army that attacks tonight: Raiders, Brutes, Casters or Ambushers. |
| **bond** | How close you are to a unit. |
| **heart** | A step on a heroine's bond bar (5 hearts). Each heart opens a scene. |
| **Hang Out** | Spending an evening with one heroine, for gold. |
| **night 0** | The short first night of a run: 3 fights against wild animals, before the first day. |
| **advisor** | The heroine you pick at the start of a run. She stands with you on the wall every day of that run. |

The between-run upgrade is always "castle level", and the in-run gold buy is always "Upgrade Keep". They
never share a name, so players can't mix them up.

---

## 4. A run from start to end

### Shape of a run

A run opens in a fight, not on the wall. **Night 0** is a short first night of 3 fights against wild animals,
so you put your first units on the board before you ever see the castle by day. After that come **10 nights of
5 fights**, 50 fights in all, with a day before each one. You win the run by beating Lord Malgrave at the end
of night 10. You lose when castle health reaches 0.

### Night 0: the first night

You arrive at Greywall at dusk with 10 gold, and the shop is already open. Night 0 is a normal prep and fight
night with a team size of 3, but the enemies are **wild animals** from the forest instead of Malgrave's army:

| Fight | Enemies |
|---|---|
| 1 | 2 Wolves |
| 2 | 2 Wolves and a Boar |
| 3 | a Bear (elite, with the "!" mark) and 2 Wolves |

Wild animals all fight in melee and move 25% faster than soldiers. Wolf is a 1-cost body, Boar a 2-cost body
with +25% health, and Bear a 3-cost body; they use the same cost tables as every other unit. Night 0 has no
night modifiers, and its fights pay gold like any other fight (+5, +1 for a win, +3 for the elite). A lost fight
does castle damage by the normal rule. Night 0 doesn't count toward the 50 fights, the wave budget formula or
Renown. After fight 3 the sun comes up, and the first day starts on the wall.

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
and 10. Each kind has its own shield: calm is small and round, normal is plain, hard has spikes and a "!",
and boss nights are bigger with a crown. Pointing at a shield says what it is ("Night 8: a hard night with 2
night modifiers."). The Watchtower shows the enemy types and night modifiers ahead (section 6).

**How long a run takes:** 53 fights of about half a minute each at ×1, a prep of about half a minute before
each one, and a short day before each night, so about 1 to 1½ hours. The game saves after every action, so you can stop at any time and come back to the same
screen.

### Starting a run

The Start a run screen asks two things:

- **Your advisor:** pick one of the 8 heroines. She stands with you on the wall every day of this run, gives
  you a short tip about tonight, and her Hang Out button is right there on the day screen. She also brings her
  **heroine night** (section 5): one normal night of the run with a small rule of hers that works if she
  fights. She doesn't need to be in your army, so pick whoever you like. The tutorial run has no pick: Isolde
  is your advisor.
- **Difficulty:** one row with every choice in it: Story, Normal, and difficulty levels 1 to 5. Levels you
  haven't opened yet show a lock and say how to open them (section 6).

When you pick a heroine, her picture, a short line about her and her night ("Her night: Isolde's drill. If
Isolde fights, ...") show next to the row of heroines. Then "Start the run" begins night 0.

### What carries over between nights

Everything: your board, your bench, every unit's stars and place, your gold, castle health, Keep tier, run
buys and boons. Night buys end when the night ends. Nothing is sold or refunded at night end.

### Gold

Gold is the only money in a run. It never carries over to the next run, and it never turns into Renown.

| Source | Gold |
|---|---|
| Start of the run (night 0) | 10 |
| Castle income (start of each day) | 3 + the night number (4 before night 1, 13 before night 10) |
| Every fight | +5 |
| Every fight won | +1 more |
| Winning an elite fight | +3 more (not when the elite wears gear: then the gear is the prize) |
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
shows what's at stake on the top plate, under the gold for a win and a loss: "Lose: up to 6 castle damage".

Without the Walls, castle health never heals by itself. With the Walls, your builders fix part of the damage
every dawn for free, and the Walls also sell Repair for when you need more (section 6).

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
  level 2: the 10th is at the left end of the wall).
- Only units stand on the board. One unit per hex.
- During prep the next wave shows as grey "ghost" enemies on dashed red rings, solid enough to count, so you
  can place against it. Point at one (or move the controller cursor onto it) to read its sheet.

### Prep (before every fight)

Prep has no timer. You get a **free new shop before every fight**. Then you buy, sell, move units and press
**Start fight**.

- **Shop:** 5 units at a time. **Reroll** costs 2 gold. **Lock** keeps the shop for the next fight and is free.
  Each card shows the unit's face, name, traits and price, in a frame colored by cost (1 stone grey, 2 green,
  3 blue, 4 purple, 5 gold). A card whose unit you own shows how many copies you have toward the next star
  ("2/3") and glows gold when buying it finishes a combine. The odds for your Keep tier sit by Reroll, in the
  same cost colors. Pointing at a card shows what her traits on the board would become ("Knight 2 → 3").
- **Buy:** a bought unit goes onto the board if there's room, else onto the bench.
- **Sell:** gives back everything you paid. A unit you got for free sells for 0. While you drag a unit with the
  mouse, the shop row turns into one "Sell for N gold" area; drop the unit there to sell it.
- **Combine:** three copies of a unit become one 2-star unit, and three 2-stars become a 3-star. This works on
  the bench and the board. You can always buy the copy that finishes a combine, even with a full bench.
  A combine is a moment: the copies fly into the kept unit, a gold flash and a star stamp, and her stars pop
  in one by one while she hops.
- **Team size:** only that many units fight. Extra units wait on the bench.
- **Gear:** move gear between your units, or take it out of the gear chest (see "Gear" below).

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
cut units stay in the balance table (`reference/balance/`), not in the game data.

**How stats are made** (already worked out in the table): base numbers by cost, then a change by role
(Front, Shooter, Caster, Healer, Fighter, Sneak), then stars, then traits and buys. See
[`reference/balance/README.md`](../reference/balance/README.md).

### Traits

Each unit has two or three traits. Put more units with the same trait on the board, and the trait turns on.
Each different unit counts once (copies don't count twice).

<!-- gdd-check: traits -->
| Trait | Turns on at | What it gives |
|---|---|---|
| Knight | 2 / 4 | Knights get +20 / +45 armor. |
| Archer | 2 / 4 | Each attack gives Archers +5% / +10% attack speed (up to 5 times). |
| Mage | 2 / 4 | Mage abilities hit and heal 20% / 50% harder. |
| Cleric | 2 / 3 | All your units start with a 100 / 220 shield for 6 s. Clerics heal 20% / 40% more. |
| Royal Guard | 2 / 4 | Royal Guard get +15% / +30% health. |
| Order of the Flame | 3 / 5 | Flame units' attacks burn for 20% / 40% of their attack each second, for 3 s. |
| Elven | 2 | Elven units dodge 15% of attacks. |

In the game each trait's text says what it does first, then each step with its number: "Knights get extra
armor, so attacks hurt them less. At 2: 20 more armor. At 4: 45 more armor." The traits panel says under its
title that the step numbers are how many units each step needs.

Only two Elven units are in the 20 (Lirael and Thalia), so Elven has one step at 2. The Armory's **Banner**
buy (section 6) counts one more unit for a trait you pick, so bigger trait plans are possible.

Every trait must fit who the unit is: the unit's title, weapon, ability and story. A healer is a Cleric, a
spell caster is a Mage, and a unit with a bow or crossbow is an Archer. Sera and Astrid are Mages because
they fight with fire and ice swords, Kes is a Mage because her arrows burn, and Greta is a Knight because she
wears plate.

Trait checks the data must pass: every trait has at least two units costing 1 or 2 (so Keep tier 1 can turn
it on), and no two traits share more than six units. Knight and Royal Guard share six (Hilde, Magda, Isolde,
Greta, Roland and Astrid), because the castle's own soldiers are mostly knights.

### How a fight works

Like Teamfight Tactics, and the same every time for the same seed (section 11).

- Every unit walks to the nearest enemy and attacks it. There's nothing else on the board to hit.
- **Target:** the nearest enemy in range; if there's none, the nearest by steps. Ties go to the shortest
  distance, then the lowest id.
- **Moving:** the shortest path on the hex grid, with a fixed neighbor order (E, NE, NW, W, SW, SE). If the
  next hex is taken, the unit waits a tick; after 10 ticks of waiting it steps around.
- **Mana:** +10 per attack, +5 when hit (at most once every half second). A full mana bar casts the ability.
- **Clock:** 20 ticks a second. A fight lasts at most 35 s (45 s with a boss). From 25 s on (15 s on a Short night), every hit
  deals +50% ("Final rush"), so fights always end.
- The fight ends when one side has no units left. Time out is a loss. If both sides fall on the same tick, it's
  a win.
- Crits deal ×1.5. Dodge and crit chance are capped at 80%.
- **Speed:** ×1, ×2, ×4 or ×0.5. The speed you pick stays for the next fights. From run 2 you can skip a fight
  to its result: the Skip button, or hold Space or R2 for half a second.

### Fight result

The result is a slim band over the shop shelf, so the board with the units still standing stays in view, and
the battle tally stays up on the right. A win shows for 2 s, a loss for 3.5 s, then the next prep comes (or it
waits for a press, as a setting). It also waits when you point at it or move off its Next button, and the end
of a night, the end of the run and the Final stand always wait for a press.

- WIN or LOSS, the gold you earned, castle damage on a loss, and bond over each unit that earned it.
- **The why line.** One plain sentence about what happened, in the first heroine's voice if one is on the
  board. On a loss it names something you can change: "Their Ambushers jumped your archers.", "Your front row
  was too thin.", "The Knight trait needed 1 more unit." On a win it names the star: "Maren did 38% of your
  damage." With a heroine on the board, the first one (front row first) says it and adds a short
  line of her own: Isolde: "Maren did 38% of your damage. Good work. Keep it that way."
- **Tally:** one press opens a sheet with each unit's damage dealt, damage taken and healing done. Bond gained
  shows over each unit on the result itself.

### Enemy types

Each night has one enemy type (bosses bring their own army). Each type has one rule, and each one is the
reason to pick a different Camp order (section 6).

| Enemy type | Rule | Best answer |
|---|---|---|
| **Raiders** | Many fast fighters: +20% attack speed, and +20% damage for the first 5 s. | Shield wall (armor for your front row) |
| **Brutes** | Fewer, bigger fighters: +25% health, −10% attack speed. | Drill (more attack) |
| **Casters** | Strong spells: abilities deal +25% damage, and they start with 20 mana. | Feast (more health) |
| **Ambushers** | At the start of a fight they jump next to your back-row units and attack them first. | Place your back row well, Holy water |

Every enemy type has a melee body and a ranged body for each cost (1 to 5), built from the same cost tables
as your units. Waves are about 60% melee and 40% ranged (Ambushers 40 / 60).

**Elites:** the 5th fight of every normal night is the **elite fight**. Its strongest enemy is an elite: one
star higher than its budget buys (max 3-star), with a "!" mark, and tonight's enemy type rule counts double.
Night 0's Bear is the one exception: it's a 1-star elite with the "!" mark, and night 0 has no enemy type.

### Gear

Gear is kit you take from the enemy. A piece gives one of your units a new thing to do in a fight, like
stunning with her first hit or jumping to the enemy's back row. It asks one question nothing else in the game
asks: who carries it?

**When it's on.** Gear turns on once you build the **Armory** (castle level 2). It never shows in the tutorial
or on night 0. (Testers can turn it on in every run with the `gear_every_run` setting or the `gear` command line
switch.)

**The elite wears it.** On nights 1, 3, 4, 6 and 8 the elite wears one piece from that night's enemy type, picked
by the run's seed, and he fights you with it. With the boons after nights 2, 5 and 7, every night from 1 to 8
gives one run-long reward. In prep his ghost on the field has the piece's badge with a gold ring, his sheet's
Gear row says "Win this fight to take it", the empty sheet's "Next fight" names it, and the purse line reads
"Win +6 gold and the chain, lose +5 gold". The Watchtower shows it ahead ("Night 4: Brutes,
carrying a Brute's chain"), and the day screen says when tonight's elite carries one. On those nights the
elite's budget is ×1.11 instead of ×1.15, and he pays no +3 elite gold.

**Win: "Who gets it?"** After the elite fight you won, the right panel asks **Who gets it?** with the board in
view: the piece, its rule and where it came from. Pick a unit on the board or the bench (the units it suits
have a soft gold ring), or press **Put it in the chest**. When the chest is full, that choice is **Melt it
down: +3 gold**. Pointing at a unit shows what changes for her. If she already wears a piece, hers goes to the
chest, or with the chest full it comes off and you choose for it next. The first time, your advisor says,
"Give it to someone on the wall. You can move it before any fight." If you leave the game first, Who gets it?
comes back at the start of the next prep.

**Lose: buy it back.** If you lose the elite fight, a trader brings his piece to the gate at the next dawn, and
the Armory sells it back for 3 gold (not a power buy). The offer lasts that one day. A bought-back piece waits
for Who gets it? at the start of the night's first prep. Since the elite's +3 gold is gone on these nights,
winning and losing him stay 3 gold apart, as before, and gear never pays you for losing.

**Wearing and moving gear (prep only):**

- **One piece per unit.** Moves are free in prep and never in a fight.
- **The gear chest** hangs on the wall at the bench's left end, left of the 10th slot, with 3 slots for spare
  pieces.
- **Mouse:** click a piece in the chest, then click a unit (or drag it onto her). To move a worn piece, press
  **Move it** on her sheet's Gear row, then click another unit (two pieces swap) or the chest. Drop a chest
  piece on the shop to melt it down for 3 gold.
- **Controller:** L1 / R1 step through four stops: shop, bench, board and chest. A on a chest piece picks it
  up, then A on a unit puts it on, and B puts it back. A on the board always picks up the unit; to move her
  piece, press right past the board's edge to reach **Move it** on her sheet and press A there. Y on a chest
  piece melts it down.
- **Selling** a unit sends her piece to the chest; the sell area says so ("Sell for 6 gold. Her gear goes to
  the chest."), or that it melts down for 3 gold when the chest is full. When three copies combine, the kept
  unit keeps her piece (or takes the other copy's), and a second piece goes to the chest.

**Where it shows.** Each unit's piece is a small round badge by her health bar, in the piece's own picture
(stand-in art in the UI style until painted art comes). The badge pulses when the piece works in a fight. Her
sheet has a **Gear row**: the name, the rule and where it came from ("Taken from a Brute elite, night 3."). While
you hold a piece over a unit, her sheet shows the change first ("With the Raider's hooked axe: First hit: no
stun → a 1.5 s stun", or "Swaps with the Brute's chain."). The battle tally gives a gear line under her row
("Brute's chain: pulled 2 enemies for 4 s").

**The eight pieces** (two per enemy type; each number is a starting point for the bots to tune):

| Taken from | Piece (picture) | Rule | Suits |
|---|---|---|---|
| Raiders | **Raider's hooked axe** (short axe with a hook) | Her first hit each fight stuns the target for 1.5 seconds. | Fighter, Front, Sneak |
| Raiders | **Raider's war horn** (cow horn on a cord) | When the fight starts, she and the units next to her get a tenth of their mana. | Front or Fighter beside a Caster or Healer |
| Brutes | **Brute's chain** (heavy chain) | When the fight starts, the 2 enemies nearest her have to attack her for 4 seconds. | Front |
| Brutes | **Brute's maul** (iron-bound maul) | Every third hit knocks the target back one hex. | Front, Fighter |
| Casters | **Caster's rune staff** (crooked staff with runes) | She starts each fight with a fifth of a bar of mana more. | Caster, Healer, Shooter |
| Casters | **Caster's seeing stone** (cloudy stone on a chain) | When she picks a target, she goes for the enemy with the most mana. | Shooter, Sneak, Caster |
| Ambushers | **Ambusher's grapple** (rope and hook) | When the fight starts, she jumps next to the enemy back row. | Fighter, Front |
| Ambushers | **Ambusher's dark cloak** (dark green hooded cloak) | Enemies can't pick her as a target for the first 3 seconds. | Shooter, Caster, Healer |

Every role has at least two good pieces. A piece changes what one unit does and is never a plain "+X%": no
armor piece (that's Shield wall), no trait piece (Banner), no shield, heal or revive piece (Holy water, Clerics,
Second Wind), no burn piece (Flame) and no range piece every Shooter would need. The horn is worked out once,
from where everyone stands at the start, so it's never an aura that moves. The mana pieces give a share of the
bar, so they're worth the same on any cost. The study started them at a third (horn) and a half (staff), but
with every elite wearing the same piece the bots then won 92% of runs, so they're now a tenth and a fifth. The seeing stone keeps the target she picked while it stands. An
Ambusher elite already jumps, so the grapple adds nothing for him. There's no crafting, no rarity and no pick
screen.

Gear only adds to the unit that wears it, so a fight with no gear on anyone plays exactly as it did before
gear existed (the golden fights and locked hashes check it). The run save keeps the chest, a piece waiting for
Who gets it?, the trader's piece and what each unit wears (and the night it was taken). The bots place gear by
the Suits column and their last fight's tally, and buy back a lost piece when they have 3 gold to spare.

### Night modifiers

From night 2 on, each normal night has one night modifier, and hard nights (3 and 8) have two. Boss nights
have none: the boss's rule is the twist. Some modifiers help you, so a night modifier is something to use, not
only something to survive. Every modifier is one of three kinds (the same kinds as in 1.0, section 15): a
**Help** is good for you only, a **Twist** changes the fight for both sides, and a **Hurt** is bad for you
only. In code a Hurt is mild or heavy; players only ever see "Hurt".

| Modifier | Kind | Rule |
|---|---|---|
| Clear sky | Help | Your Archers and Shooters have 1 more range. |
| Holy night | Help | Your Clerics and Healers heal 25% more. |
| Payday | Help | +2 gold for every fight you win tonight. |
| Fog | Twist | All ranged units (both sides) have 1 less range. |
| Rain | Twist | Burns deal half damage. |
| Frost | Twist | All abilities cost 10 more mana. |
| Mud | Twist | Every unit on both sides moves 40% slower (a hex step takes 1.4× as long). |
| Short night | Twist | The Final rush starts at 15 s, not 25 s. |
| Horde | Twist | Up to 4 more enemies than usual, from the same budget, so they have fewer stars. |
| Full moon | Hurt (mild) | Enemies attack 10% faster. |
| Siege ladders | Hurt (heavy) | Every fight has one more enemy. |

**Pick rules.** All modifiers for the run are rolled at the start from the run's seed.

- No modifier comes twice in a run.
- A hard night is one heavy Hurt and one Twist, never two Hurts. The MVP has one heavy Hurt (Siege
  ladders), so one hard night gets it and the other gets the mild Hurt (Full moon).
- Heavy Hurts only come on hard nights. A normal night rolls one from all the Helps, Twists and mild Hurts
  that are still left.
- Two modifiers that work the same way never share a night (Siege ladders and Horde both add enemies, so
  they never come together).
- Difficulty 4's third modifier on a hard night is a Hurt if one is left, else a Twist.
- If the list for a slot runs dry, the night takes the nearest kind that is left. Only when every modifier
  is used up can one come back.

**Heroine nights.** Your advisor brings her own night to the run. It takes the place of the modifier on one
normal night (2, 4, 6, 7 or 9, picked from the run's seed) and shows on the run map from the start: that
night's shield is in her house color with a heart, and its tip names her night. Its rule only works if she is
in the fight, so a heroine you don't own never makes the night worse. Each is a Help or a Twist and stays
small. On the dawn after it, she gives +2 bond, whether you won or lost and whether she fought, and the day
screen says so under her dawn line. The eight are in the table in section 15.

### Bosses

| Night | Boss | Rule |
|---|---|---|
| 5 | **Brannoc the Ram** or **Vex the Night Hunter** (random) | Brannoc charges at the start, pushes your front row back one hex and stuns it for 1 s. Vex vanishes every 6 s and comes back behind your lowest-health back-row unit. |
| 10 | **Lord Malgrave** | At half health he calls two elite guards and gets a shield of 20% of his max health. |

A boss uses 40% of the fight's budget and leads a wave of his own soldiers. Lord Malgrave says a voiced line
before each boss fight (text on the boss card until voices come in). Beating the night 5 boss gives a pick of 1
of 3 boons.

The prep before a boss fight opens with a **boss card**: the boss's name, the rule in one line, how to beat it,
and Malgrave's line. On the field the boss is bigger than its soldiers and has a name plate, and in the fight a
named boss health bar sits on the empty bench row. A lost boss fight's why line names the boss's rule
("Brannoc's charge broke your front row."). The words live in `data/text/boss_lines.json`.

**Final stand.** If you lose to Malgrave and the castle still stands, the run isn't over yet. You take the
damage, get +10 gold and a new prep, and face him one last time in the Final stand. The result says so ("The
castle still stands, so you get one last fight against him"), the banner reads "The Final stand", and the boss
card comes back with Malgrave's Final stand line. Win it and you win the
run. Lose it and the castle falls, and the run ends with the game over scene. Difficulty level 5 has no Final
stand.

### Waves

Waves are made by the game from the night's seed, never by hand, and the ghost preview always matches the
real fight. The whole night is known ahead: point at a fight's shield on the night banner to see its wave
in short (how many enemies, elites, stars, or the boss).

Each fight has a **budget** in unit gold (a 1-star unit is worth its cost, a 2-star 3× its cost, a 3-star 9×
its cost). The fight number counts through the whole run, from 1 to 50:

`budget = 4 + 1.6 × fight number`

- Elite fights get ×1.15 (×1.11 when the elite wears gear) and boss fights ×1.25.
- Nights 1 and 2 are softer: ×0.85.
- From fight 12 on, every enemy also gets +0.7% health and attack for each fight past 11, so late enemies keep
  up with your stars even when the team size cap is reached. The design planned +1.0% in a run with gear, but
  then the bots won 2 points fewer runs with gear than without it, so for now the step is +0.7% either way.
  It's the first knob to turn if gear gets stronger.
- The budget table is made from the data and checked by CI, so the doc and the game never disagree.

Max enemies in a fight = team size + 2. Budget left over makes enemies stronger (more stars), not more
numerous. Melee enemies stand in the two enemy rows nearest you, ranged in the back two, and the most
expensive ones stand in the middle.

---

## 6. Day: the castle

### The day screen: dawn on the wall

The day opens on the castle wall at dawn. You look out over the same field the fight happened on, with last
night's damage still there, and tonight's enemy banners waiting in the tree line. Your advisor stands on the
wall walk in the middle. Everything you do every day is on this screen:

- **Across the top:** the day number, the run map (ten night shields, the night you're on, the bosses on
  nights 5 and 10, and whatever the Watchtower has scouted) and castle health.
- **Greywall, on the left:** your gold, and under it "Gold since last dawn", a short ledger: Castle income,
  Interest (only once you own the Bank's Interest), Combat (gold from last night's fights), Spent and Total.
  Under the ledger, **Ready to buy** is a shortcut to the castle grounds' buys you can use today ("From the
  castle grounds"). The most useful come first: the Camp order that fits tonight's enemy type (marked "Best
  tonight"), Upgrade Keep, other night buys, then run buys. A run buy that can't pay back before night 10
  any more goes last, greyed, with "Too late in the run to pay back." Each line shows only the buy's name,
  what it does and its price, and pressing a line buys it. "See all in the castle grounds" ends the list,
  and "Turn to the castle" sits below the panel. On day 1 of your first two runs only the two most useful
  buys show, with one line from your advisor pointing at them; the rest shows from day 2.
- **Your advisor, in the middle:** one short tip about tonight in her own voice, and her **Hang Out** button
  with its price. A glowing heart shows when she has a heart ready (section 8).
- **Tonight, on the right:** the night number, its kind and its 5 fights, the enemy type and night modifiers
  with one line each on what they do (always shown for tonight; the Watchtower shows the nights ahead), team
  size and when it grows ("3 units on the board tonight, 4 from night 2."), and the run's goal ("Hold the
  castle for 10 nights. If castle health hits 0, the run ends."). **Start night** sits below the panel, as
  the main wax seal at the bottom right.
- **A dawn line:** when a heroine is on your board, she may say one short line in a small bubble (from the
  writer's dawn lines, section 8).

**Turn to the castle** turns the camera from the wall to the castle grounds (about 0.6 s), where every
building sits. Click a building to see what it sells. Hang Out with any heroine from your advisor's button or the Great Hall
spot (Hang Out never needs a building).
"Back to the wall" takes you up again.

The castle grounds use the same screen between runs, where you spend Renown instead of gold. The day screen
look is in section 9.

### Buildings

Every building is **permanent**. You build it once with Renown between runs, and it stays yours forever. The
Keep and the three buildings from the tutorial (Barracks, Bank and Training Field) are free, and every other
building costs Renown to build. Higher levels cost Renown too.

During a run you spend gold on three things: units, Keep upgrades, and buys inside your buildings. You can buy
as much as you like in a day, as long as you have the gold.

There are three kinds of buy:

- **Night buys** (moon icon) only last for tonight. After you use one, you have to wait before you can buy it
  again: 1 night for small buys and 3 nights for big ones. The button tells you, for example "Ready in 2 nights".
- **Run buys** (banner icon) last for the rest of the run. They get more expensive each time you buy them, and
  the tag always shows the next price.
- **One-off buys** (no icon) give you something right away that then is simply yours: a unit (Hire, Train
  recruit, Pick a guard), castle health (Repair) or an evening (Hang Out, Dinner). They have their own rule for
  how often you can buy.

**Buying a lot in one day costs extra.** The buys that make your army stronger in fights are **power buys**:
Drill, Feast, Shield wall, Boiling oil, Holy water, Battle plan, Champion, Banner, Blessing and Train recruit.
On the same day, your 3rd power buy costs 5 gold more, your 4th costs 10 more and your 5th costs 15 more. Every
other buy (Upgrade Keep, Hire, Pick a guard, Muster, Savings, Interest, Loan, Repair, Archer's shot, Open the
gate, Trader, Hang Out, Dinner) is never a power buy and never costs extra. You can still go all in
on a boss night, but you'll pay for it.

**Camp orders:** Feast, Drill and Shield wall are three versions of the same order, so you can only give one of
them a night, and then you wait 1 night before you can give any of them again. Each one works best against one
type of enemy, so it pays to scout first and pick the right one.

### The 11 buildings

"Level 2" and "level 3" are upgrades you buy with Renown between runs.

**What each building is and what it does by itself**

<!-- gdd-check: buildings -->
| Building | How you get it | What it does by itself |
|---|---|---|
| **Keep** | Free. You start with it. | It's where you buy Upgrade Keep (section 4). From castle level 3, Hire shows you 4 units instead of 3. |
| **Barracks** | Free. You build it in the tutorial. | A free unit joins your bench every night. When your bench is full, you get 2 gold instead (see the levels below). |
| **Bank** | Free. You build it in the tutorial. | Nothing. You go there to turn gold now into more gold later. |
| **Training Field** | Free. You build it in the tutorial. | Nothing. You go there to train your army. |
| **Walls** | 20 Renown. | Your builders fix the castle every dawn for free: 1 health at level 1, 2 at level 2, 3 at level 3 (never above your max). Each level also gives your castle 5 more max health. |
| **Great Hall** | 20 Renown. | Level 1: your first Hang Out each run is free. Level 2: your first Hang Out each day is free, and Champion. Level 3: Dinner. |
| **Kitchens** | 30 Renown, from castle level 2. | Nothing. You go there for a Feast. |
| **Armory** | 30 Renown, from castle level 2. | Gear turns on: elites on nights 1, 3, 4, 6 and 8 wear gear you can take (section 5, "Gear"). You also go there for armor, Banners and to buy back gear. |
| **Watchtower** | 30 Renown, from castle level 2. | Shows the enemy type and night modifiers ahead: 2 nights at level 1, 4 nights at level 2, the whole run at level 3. Archer's shot is the same at every level. |
| **Chapel** | 30 Renown, from castle level 2. | Nothing. You go there for boons and Holy water. |
| **War Room** | 50 Renown, from castle level 3. | Nothing. You go there for a Battle plan. Level 2: Battle plan waits 2 nights instead of 3. Level 3: the extra unit from Battle plan starts each fight with full mana. |
| **Gatehouse** | 40 Renown, from castle level 3. | Nothing. You go there for better shops. Level 2: Trader gives 5 free rerolls instead of 3. Level 3: Open the gate waits 1 night instead of 2. |

**What each level adds**

Every level you can buy changes something you can see in a run. Levels 2 and 3 never just repeat level 1.

| Building | Level 1 | Level 2 | Level 3 |
|---|---|---|---|
| **Keep** | Upgrade Keep and Hire. | | |
| **Barracks** | A random 1-cost unit every night. From night 5 on, 2 gold instead. | A copy of a 1- or 2-cost unit you own, every night of the run. | You pick 1 of 3: copies of 1-, 2- or 3-cost units you own. |
| **Bank** | Savings once a run, and Interest. | Savings twice a run. | Savings 3 times a run, and Loan. |
| **Training Field** | Drill: +6% attack. | Drill: +8% attack, and Train recruit. | Drill: +10% attack, and every unit starts each fight with 20 mana. |
| **Walls** | +5 max health. Fixes 1 health every dawn. | +10 max health. Fixes 2 every dawn. Boiling oil. | +15 max health. Fixes 3 every dawn. |
| **Great Hall** | Your first Hang Out each run is free. | Your first Hang Out each day is free, and Champion. | Dinner: once a run, every heroine you own gets 4 bond. |
| **Kitchens** | Feast: +6% health. | Feast: +8% health. | Feast: +10% health, and it heals your castle by 2. |
| **Armory** | Shield wall: +6 armor. | Shield wall: +9 armor, and Banner twice a run. | Shield wall: +12 armor, and a third Banner. |
| **Watchtower** | See 2 nights ahead, and Archer's shot. | See 4 nights ahead. | See the whole run, on the day screen too. |
| **Chapel** | Blessing: a random boon. | Blessing: pick 1 of 2 boons. Holy water. | Blessing: pick 1 of 3 boons. |
| **War Room** | Battle plan. | Battle plan waits 2 nights instead of 3. | The extra unit from Battle plan starts each fight with full mana. |
| **Gatehouse** | Open the gate and Trader. | Trader gives 5 free rerolls instead of 3. | Open the gate waits 1 night instead of 2. |

**What you can buy in each building**

🌙 = night buy (lasts tonight only). 🚩 = run buy (lasts the rest of the run). "Wait" means how many nights
you have to wait before you can buy it again.

<!-- gdd-check: buys -->
| Building | Buy | What it does | Gold | How often |
|---|---|---|---|---|
| Keep | **Hire** | You see 3 units and pick 1. It joins your bench right away. One of the 3 is always a copy of a unit you own, so it's a good way to finish a 2-star. | Unit's price + 4. Each hire after that costs 2 more. | Once a night |
| Barracks | **Pick a guard** (level 3) | You see 3 free guards, copies of 1-, 2- or 3-cost units you own, and pick 1. It joins your bench right away. If you don't pick, one of the 3 joins when the night starts. | Free | Once a night |
| Barracks | **Muster** 🚩 | Units of one trait you pick show up 50% more often in your shop. | 8, then 12, then 16 | Up to 3 times a run |
| Bank | **Savings** 🚩 | You get 2 extra gold at the start of every night. | 10, then 15, then 20 | 1 at level 1, 2 at level 2, 3 at level 3 |
| Bank | **Interest** 🚩 | When a night starts, you get 1 extra gold for every 10 gold you still have (up to 3). | 10 | Once a run |
| Bank | **Loan** 🌙 (level 3) | You get 15 gold now and pay back 20 at the next dawn. What you can't pay then stays owed and is paid at the dawn after. The day ledger shows it. | Free | Wait 2 nights. Not on night 10, and not while you still owe one. |
| Training Field | **Drill** 🌙 | Your whole team hits harder tonight: +6% attack (+8% at level 2, +10% at level 3). At level 3, every unit also starts each fight with 20 mana. Best against Brutes. | 8 | One Camp order a night, then wait 1 night |
| Training Field | **Train recruit** (level 2) | One of your 1-star units becomes a 2-star right away. The 2 extra copies come out of the shop pool, and it sells for what a 2-star made of 3 copies sells for. | 4 × the unit's cost + 6 (10 for a 1-cost). Each one after that costs 3 more. | Once a night |
| Walls | **Repair** | Your castle gets 5 health back. | 6. Each repair after that costs 2 more. | Any time |
| Walls | **Boiling oil** 🌙 (level 2) | Every enemy has 8% less health tonight. | 10 | Wait 3 nights |
| Great Hall | **Hang Out** | Spend the evening with one heroine for +6 bond (you don't need to own her, and you don't need the Great Hall built). With a heroine it plays her ready heart scene, or else a short evening with her or a favorite moment you pick (section 8). | 3, and 5 for a second one that day | Once per heroine a day |
| Great Hall | **Champion** 🚩 (level 2) | One heroine gets 15% more health and attack, and +1 bond for every night she fights. | 15 | Once a run |
| Great Hall | **Dinner** (level 3) | A dinner in the Hall with everyone at the table: every heroine you own (bench and board) gets +4 bond. | 8 | Once a run |
| Kitchens | **Feast** 🌙 | Your whole team has more health tonight: +6% (+8% at level 2, +10% at level 3). At level 3 your castle also gets 2 health back. Best against Casters. | 8 | One Camp order a night, then wait 1 night |
| Armory | **Shield wall** 🌙 | Your front row has more armor tonight: +6 (+9 at level 2, +12 at level 3). Best against Raiders. | 8 | One Camp order a night, then wait 1 night |
| Armory | **Banner** 🚩 (level 2) | Pick a trait: it counts one more unit whenever at least one of its units is on your board, so you can reach a bigger trait bonus. Each trait can have one Banner. | 20, then 30, then 40 | Twice a run (3 times at level 3) |
| Armory | **Buy back gear** | A trader brings the piece the elite wore last night; it waits for Who gets it? in the next prep. Not a power buy. | 3 | Only on the dawn after you lose to an elite who wore gear |
| Watchtower | **Archer's shot** 🌙 | An archer on the tower takes out one random enemy from tonight's first wave before the fight starts. A cheap way to save gold early in the night. | 4 | Wait 1 night |
| Chapel | **Blessing** 🚩 | You get a boon (see below). Level 1: random. Level 2: pick 1 of 2. Level 3: pick 1 of 3. | 10, then 20, then 30 | Any time |
| Chapel | **Holy water** 🌙 (level 2) | Every unit starts each fight tonight with a shield worth 8% of its max health. | 8 | Wait 3 nights |
| War Room | **Battle plan** 🌙 | One extra unit can fight on your board tonight. At level 3 that unit starts each fight with full mana. | 15 | Wait 3 nights (2 from level 2) |
| Gatehouse | **Open the gate** 🌙 | 4- and 5-cost units show up more often in tonight's shops (4-cost +4%, 5-cost +2%, fewer 1-cost). | 10 | Wait 2 nights (1 at level 3) |
| Gatehouse | **Trader** 🌙 | You get 3 free rerolls tonight (5 from level 2). | 4 | Wait 1 night |

Even without scouting, the run map shows which nights are hard and which have a boss. The Watchtower tells you
more: instead of "night 8 is hard", you see "night 8 is Casters with Frost", so you know to save Feast for it.

### Boons

Boons are run-long bonuses. There are two pools, and every boon in both is built from the same shared
effects (a stat or starting mana for some of your units, gold, castle health, or bringing back the first unit
to fall).

- **Boons** (12) come from the night 5 boss (pick 1 of 3) and the Chapel's Blessing. For example: "Your
  Knights start each fight with 20 mana", "+2 gold for every fight you lose", "Your first unit to fall in a
  fight comes back with 30% health".
- **Small boons** (12) come from a pick of 1 of 3 after nights 2 and 7, before the day. They are weaker than
  boons, but they come early, so each run gets a direction from the start. One of the 3 is always for a trait
  that a unit on your board has, so the pick pushes a build. There is one small boon for each of the 7 traits,
  and 5 for everyone:

| Small boon | What it does |
|---|---|
| Squire's Shield | Your Knights get 10% more armor. |
| Steady Aim | Your Archers attack 5% faster. |
| Small Prayer | Your Clerics heal 10% more. |
| First Spark | Your Mages start each fight with 10 mana. |
| Leaf Song | Your Elven units' abilities hit 10% harder. |
| Royal Bread | Your Royal Guard units get 6% more health. |
| Hot Coals | Your Flame units hit 5% harder. |
| Whetstone | Your melee units hit 4% harder. |
| New Boots | Your 1-cost units get 8% more health. |
| Small Purse | Get 6 gold right now. |
| Spare Coins | +1 gold for every fight you lose. |
| Fresh Mortar | Your castle gets 4 more max health, and 4 health back now. |

The boss and the Chapel never offer small boons. A boon never repeats in the same run, and a pick you
haven't made yet is saved with the run.

### Castle levels (between runs)

<!-- gdd-check: castle -->
| Castle level | Renown | Also needs | Opens |
|---|---|---|---|
| 1 | free | build tutorial | Keep, Barracks, Bank and Training Field for free; Walls and Great Hall can be built |
| 2 | 60 | reach night 4 once, or play 4 runs | Kitchens, Armory, Watchtower and Chapel can be built; +1 bench slot |
| 3 | 150 | reach night 7 once, or play 8 runs | War Room and Gatehouse can be built; Hire shows 4 units |
| 4 | 250 | win a run on Normal or harder (a Story win doesn't count) | difficulty levels 2-5 |

Building a new building costs 20-50 Renown (the table above). Levels 2 and 3 cost 40-60 and 90-130 Renown
(Great Hall 30 / 70, Gatehouse 70 / 150, War Room 90 / 180). The full castle costs about 2,540 Renown and fills
up around run 21. If that feels slow in
playtests, we lower level 3 prices by 20% first.

### Difficulty

Your first win on Normal opens difficulty 1. Levels 2-5 need castle level 4, and each opens by beating the one
below. Each level adds one clear rule, and most of its extra strength lands on nights 6-10:

| Level | Rule |
|---|---|
| 1 | Enemies have 5% more health. |
| 2 | Night buys rest 1 night longer. |
| 3 | Rerolls cost 3 gold. |
| 4 | Enemies have 5% more health again, and the hard nights get a third modifier. |
| 5 | No Final stand against Malgrave, and castle health starts 10 lower. |

Each level gives +15% Renown. Difficulty never locks story, and story never needs difficulty.

**Story** is the easiest choice on the same difficulty row: enemies have 20% less health, and the castle has +20 health. It gives
the same Renown and bond, and it's for players who mainly want the heroines' stories. Like every difficulty, you
pick it when you start a run, and it stays for that run.

---

## 7. A new player's first hour

1. **Tutorial run: 6 fights, one night.** Only units and fights. Isolde, the knight-commander, joins
   you for free at the start, and the shop sells only 1- and 2-cost units. Each fight teaches one thing: buy
   and place, the bench, a trait turning on, combining to 2-star, reroll, and a small elite fight. Isolde's
   first scene (Heart 1) plays at the end.
2. **Run end screen.** It shows Renown earned in rows that add up (nights, fights, the win, and a "Level N"
   row for the difficulty bonus), one plain line on what Renown is for, the next thing to build with it
   ("Next: Walls for 20 Renown."), bond gained this run, a short chronicle of the run and your advisor's
   last line (her own, for a win or a loss). "To the castle" has the focus when you can build something.
3. **The castle grounds.** You see a bare keep and empty ground.
4. **Build tutorial.** You build the Barracks, the Bank and the Training Field for free. The Barracks gives
   the free guard, the Bank teaches run buys (Savings), and the Training Field teaches night buys and rest
   (Drill). The tutorial pays 40 Renown, enough to build the Walls and the Great Hall, or one level 2.
5. **Run 1, the real game.** Six buys are open (Upgrade Keep, Hire, Muster, Savings, Interest and Drill), and each shows one short tip the first time it matters.
6. **After that,** Renown usually buys one or two new things a visit: the Walls and the Great Hall first, then
   the castle level 2 buildings. Each new building shows one tip the first time you visit it.

The tutorial run has a team size of 2, 3, 3, 4, 4 and 4, and its first shops are set so each lesson can
happen. It pays no Renown and doesn't count as a run played. The first "New run" offers it with a small "Skip
tutorial" next to it; skipping builds the three buildings and pays the 40 Renown at once. Players who have
already played a run never see it.

**New buys, one at a time.** Upgrade Keep is always open, and the build tutorial opens Savings and Drill. After
that each day of a run opens at most one more building buy, and a run opens at most two. Buys from buildings
you built with Renown come first. A buy that isn't open yet stays off Ready to buy and shows "This opens on a
later day" on the castle grounds.

**Tips** show one at a time on the real screen. The thing they're about is lit, the rest dims, and one
friendly sentence explains it: "Drag a unit onto the board to put it in the fight." Every tip goes to a Tips
page you can read again.

---

## 8. The heroines and their stories

### Who you are

You're the castle's lord. You have no name and no fixed face, so any player can step in. You came from far
away and took the job, and nobody makes a big deal of it. There is no princess: the title is a joke on
purpose. On your first run, a short arrival scene plays before night 0 (when the writer's text is in).
Every bond grows from fighting side by side and spending time together, never from rescue, debt or ownership.

### The eight heroines

All are adults, with stated ages of 19 or older and adult bodies and faces. Their looks will change with the
new art; their names and who they are stay.

| Heroine | Age | Who she is | Cost | Traits |
|---|---|---|---|---|
| **Isolde** (Isolde Varn), Knight-Commander | 26 | Stern, dutiful leader. She holds the front row and expects you to hold it too. | 3 | Royal Guard, Knight, Cleric |
| **Maren** (Maren Ashby), Court Mage | 22 | Sharp-tongued bookworm. Fire spells, old books. | 3 | Order of the Flame, Mage |
| **Greta** (Greta Rook), Mercenary Captain | 28 | Gruff, money-minded veteran who hides a soft heart. | 3 | Royal Guard, Archer, Knight |
| **Elodie** (Elodie Marsh), Royal Physician | 26 | Calm carer who gets bossy about your health. | 2 | Royal Guard, Cleric |
| **Sera** (Seraphine Vale), Flame Spellblade | 22 | Cocky show-off duelist who hates to lose. | 4 | Order of the Flame, Knight, Mage |
| **Wren** (Wren Halloway), Gate Warden | 24 | Shy, quiet and loyal; she speaks up only when it counts. | 1 | Royal Guard, Archer |
| **Kes** (Kestrel Dunmore), Wildfire Scout | 19 | Teasing free spirit who hates walls and loves the woods. | 2 | Order of the Flame, Archer, Mage |
| **Astrid** (Astrid of Eastmarch), Winter Duchess | 29 | Cool, proud noble who slowly lets her guard down. | 5 | Royal Guard, Knight, Mage |

All of them chose to be here. Each has a house color that shows on her bond bar and her talk screens.

### Bond

Every unit has a bond bar, saved on your profile and never lost.

- **+1 bond** for every fight you win with the unit on the board when the fight starts. Copies don't add more.
- **Hang Out** (heroines only): **+6 bond**.
- **Champion** (Great Hall): +1 bond for each night she fights.
- **Dinner** (Great Hall level 3): +4 bond for every heroine you own, once a run.
- At most **40 bond per unit per run**, from all sources. The bar then says "Full for this run".

| | Heroine (8) | Other unit (12) |
|---|---|---|
| Bar | 100 points, 5 hearts of 20 | 20 points, 2 steps of 10 |
| Each step | a heart: her scene | a short chat (about 40 words) on the fight result |
| Time to fill | 3-4 runs where she fights often | 1-2 runs |

**Bond opens every heart.** No difficulty or win is needed. A heroine you don't own in a run doesn't gain bond
from fights, but Hang Out still works with her, so a heroine who costs 4 or 5 is never out of reach.

### Hearts and scenes

| Heart | Scene |
|---|---|
| 1 | A real talk: who she is when she's not on duty. Safe for work. |
| 2 | Closer: a first kiss. Safe for work. |
| 3 | The first night together. A safe-for-work setup, then `[ADULT SCENE: her, first night]`. |
| 4 | Her biggest worry comes to a head, and she chooses to stay. Setup, then `[ADULT SCENE: her, after the worry]`. |
| 5 | She swears her shield to you. Setup, then `[ADULT SCENE: her, the oath]`. Opens her portrait in the Gallery's hall. |

- **A heart plays when you Hang Out with her.** A heart earned during a night never plays by itself. In the
  day, the heroine gets a glowing heart on the day screen. Hang Out with her (3 gold, 5 for a
  second Hang Out that day) and her scene plays. You choose the day, so you can also save it for later.
- **What a Hang Out plays.** If she has a heart ready, the Hang Out plays that heart's scene. If not, it plays
  a **short evening**: a few lines of text on a dark screen, like "You and Greta share a drink in the tavern
  after the night's fighting." It's one shared pool of simple places and activities (the gate, the wall walk,
  the tavern, the training yard) with her name filled in, then the bond goes up. No art, no voice. Or you can pick a **favorite moment** instead: a short part of one of
  her heart scenes you've already seen, marked in the writing as a moment worth seeing again. You get the +6 bond either way.
- **The Great Hall makes Hang Outs cheaper:** level 1 makes your first Hang Out each run free, and level 2 your
  first Hang Out each day, so a bigger castle means you can see more of the story without spending gold on it.
- The Great Hall is cheap (20 Renown) and the tutorial gives enough Renown to build it straight away.
- A heart that's still waiting at the end of the run stays waiting for a Hang Out in a later run.
- The first heart of the tutorial (Isolde's Heart 1) plays for free at the end of the tutorial run.
- **A heart counts as seen only when its scene has played to the end** (or you skipped it). Quit in the
  middle and it stays ready. A heart whose story isn't written yet shows "Heart N coming soon" on her card
  before you pay, plays one plain line ("This story isn't written yet.") and stays ready for later.
- Every scene can be skipped and replayed from the **Gallery** (on the title menu): each heroine's seen
  hearts, and the arrival scene. You never lose a scene.
- **Other units** (not heroines) have no Hang Out. Each of their 2 bond steps plays a short chat on the fight
  result where the step was reached, in the bond line.

### Talk scenes and lines

- **Talk scenes** show the heroine as a painted portrait that moves a little: blinks, a few expressions and
  her mouth matched to her voice (section 9). Each heroine has a waist-up talk plate with six faces besides
  her plain one (smile, laugh, shy, sad, angry, surprised). In Hang Out and heart scenes the speaking heroine's
  plate shows, and her face follows the line: the face the writer gives the beat, or a few plain words in it
  ("laughs", "blushes", "smiles"). Her round portraits everywhere are cut from the face on this plate.
- **Dawn line:** at each dawn one heroine on your board says a short line. It reacts to last night when
  something stood out (the castle is Breached, you lost no fight, you lost a lot of castle health).
- **Fight barks:** short lines in a bubble over her head (voiced once baked). She barks when she casts for the
  first time in a fight, in about one fight in three so they stay fresh, or when the team wins the elite fight
  (a heroine still standing). Never more than one per fight. A heroine who reaches a new heart in a won fight
  says a heart-reached line over her head instead (she asks to see you later).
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
  There's no gate. Bench units stand a little smaller and darker than units on the board, and show only their
  stars, so your back row stays clear.
- **Around the board:** a plain dark background.
- **Drawn by the game, never painted:** the ring under each unit (blue for yours, red for enemies), health
  bars, mana bars and star marks.

### Units

Units are painted 2D figures, seen from above at the board camera's angle, full figure, about 120 px tall.

- **How they're made:** a simple 3D body in Blender is posed by script and rendered from the fight camera as a
  hidden guide. AI paint then paints over it with the character's look, and the background is cut away. This
  keeps proportions, poses and the camera angle the same for every unit. The 3D is never shown in the game.
- **Proportions:** a bit chunky so they read at small size: about 6 heads tall, weapons 1.3-1.5× real size.
  The weapon is painted into each pose, and the pose check makes sure it reads the same in every pose.
- **Animation:** a few painted poses per unit (idle, attack, cast, hit, fall) with soft motion between them,
  plus game "juice": a spark where each blow lands, a short knock back, a brief pause on big hits, squash,
  flashes and small shakes. A falling unit holds her hurt pose, tips over away from the blow and fades in a
  puff of dust; enemies lose their helmet. The last kill of a fight plays slower.
- **Light:** units are lit by the two nearest corner torches through their painted normal maps, with a cold
  moon rim light that is stronger on enemies.
- **Spells and shots:** one shared library of effects drawn by the game (fire, frost, holy light, leaves,
  arrows, bolts, shield bubbles), picked from each unit's ability and weapon: bows shoot arrows, crossbows
  bolts, flame staffs fire, clerics light. The flat ring is only for buffs. At most 3 big effects on screen
  at once.
- The method is tested first on one unit casting one spell, compared side by side with plain 2D, before the
  other units are made.

### The day screens

Picked on 18 Dec 2026 (mocks in `day_screen/` in the project files).

- **Dawn on the wall (home):** the same place as the fight, seen by day from the wall walk: the field below
  with last night's ladders and scars, the castle grounds to the side, tonight's enemy banners in the tree
  line. The mood changes with the castle state and the night ahead (clear, rain, smoke, breach). The same
  painting gets a painted grade for each moment: dusk with torches for the title, dawn for the day (cracks and
  smoke when Damaged, a breach with fire when Breached), bright morning for a won run, and fire and smoke for
  a lost one. The advisor stands behind the wall's parapet as her talk plate, with a face that fits the
  dawn: a smile after a night with no fight lost, sad after a heavy loss, surprised when the castle is
  Breached.
- **Castle grounds:** a bigger view of the castle yard where every building stands. Locked buildings show as
  empty ground with a marker, so you can see the castle grow.
- **The castle is a Blender kit** (see [`castle-kit.md`](castle-kit.md)): every wall, tower and building is a
  piece on a grid, rendered from the day screen camera and then painted. The kit also writes a screen map, so
  every painted building is clickable in the right place. A new building later needs only its own piece.

### UI look

Picked on 18 Dec 2026: the "period" look (mocks of every screen in `screen_mocks/period/` in the project
files). Medieval look, modern words. Panels are painted oak, parchment, iron and wax, with rounded corners,
and they overlap in layers instead of sitting in a grid of boxes: titles hang on cloth ribbons, round wax-seal
buttons for the big actions ("Start night", "Turn to the castle"), and round medallions for heroines and
trait icons. Each trait has one flat color and a shield with a simple heraldic charge (a helm for Knight, a
crown for Royal Guard, a bow for Archer, a star for Mage, a chalice for Cleric, a flame for Order of the Flame,
a leaf for Elven), used the same way everywhere. Enemy types and night modifiers get their own small pictures
(a horned helm for Raiders, a raindrop for Rain), never a letter. Titles use
an old-style display font; numbers and body text use a plain, easy-to-read font.

Things the look never does, because they make a game look machine-made: the same box for everything,
everything centred, glow and glass effects, and one icon recolored to mean different things.

UI rules that hold for any look:

- **Info like the best games in the genre:** traits in a column on the left, the shop (a straight row of
  cards) and gold along the bottom, and the whole right side for the unit you point at. During a fight the
  right side turns into the battle tally (damage dealt, taken and healed: every unit's number and share of the
  team's total, copies told apart by their stars and place). Short card first, full text one
  press away. No UI sits on the board.
- **Plain gamer words** in every label and line, written the way `docs/WRITING_STYLE.md` says.
- Text you make choices with (gold, prices, odds, trait counts, castle health) is at least 20 px at
  1280 × 800. Names and flavor text can be 16 px.
- Every price shows as a number with a coin icon. Every action that costs something shows its result before
  you press it ("23 → 21 gold", "Knight 3 → 4").
- Buttons are one to three words, verb first: "Start night", "Upgrade Keep", "Hang Out".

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
| D-pad / stick | move the cursor | look at units | move between places | |
| A | buy / pick up / place | | open / buy | next line |
| B | back / put back | | back | leave |
| X | reroll | | | auto |
| Y | lock shop (tap), sell (hold) | | | skip (hold) |
| L1 / R1 | jump between shop, bench, board and the gear chest | R1: fight speed | switch tabs | log |
| L2 / R2 | R2: Start fight | switch the tally tabs (Dealt, Taken, Healed) | hold R2: Start night | |
| right stick | pick a trait in the traits panel | pick a trait | | |
| View | traits panel | traits panel | traits panel | |
| Start | pause menu | pause | pause menu | pause menu |

Mouse: click to buy, pick up and place; drag to move; right-click to go back. Keys: R reroll, E lock, hold S
sell, 1 to 5 buy a shop card, Space start fight or night, Tab fight speed, Q and W switch the tally tabs, T traits
panel, Esc pause. The night screen shows a small prompt by each of these (Reroll, Lock, Sell, Start fight, Speed,
the tally tabs): the pad button when a pad was used last, the key otherwise.

**Same place on every screen:** the main action is a wax seal at the bottom right (Start night, Start a run,
New run), and Back is at the bottom left. On menus the focused row has a gold frame and an iron pointer, and a
row you can't use is faded. On the castle grounds the stick steps to the nearest building in that direction
on the map; while a building's panel has the focus, the stick moves inside the panel.

**Title menu:** Continue, New run, Castle grounds, Gallery (scenes you've seen, to play again), Tips (the
game's words in plain English), Settings and Quit.

**Settings:** text size (normal or large), how long text stays up, fight speed (x1, x2 or x4), hold times (or
press twice instead), color-blind rings (yours get a shape as well as a color, in blue and orange), reduced
motion, after a fight (go on by itself, the default, or wait for a press), music, voice and sound volume,
fullscreen and resolution, and the adult content toggle. Settings are saved and come back the next time you
play. A setting that can't work yet (music volume before there is music, the adult toggle without its pack)
is hidden, never shown as a fake. Subtitles are always on.

**Saving:** the game saves after every buy, sell, move and day action, once per action. Quitting, a crash or a
sleep goes back to the same screen with the same shop. Each save is written to a new file first and then takes
the old one's place, and the last good save is kept beside it, so a crash mid-save never loses a run or the
castle. If you quit during a fight, Continue plays that fight to its end with the same board and seed, so it
gives the same result, and shows you how it went. You can't get a second try by quitting.

**Play log:** every run keeps a short log, one line a night: the enemy type, the night modifiers, the day's
buys, fights won and lost, castle health and the boon. The run end screen shows it as "How the run went", and
the profile keeps the last 10 runs.

---

## 11. Tech

- **Engine:** Godot 4.x, GDScript with static typing everywhere (`var hp: int`, typed arrays, `class_name`).
- **Data first:** units, traits, buys, buildings, boons, enemy types, night modifiers, bosses, difficulty
  levels, heroines, scenes and lines are Resource (`.tres`) files, never hard-coded. Night modifiers are built
  from shared effects in their data, like boons. The writing check (`tools/writing/check_text.py`) reads every
  word on screen: the text files, the data's text fields and the scripts' strings.
- **The fight sim is separate from the screen.** It runs on a fixed tick (20 a second) with a seeded random
  number generator and whole-number math (per mille, like the balance data), so it gives the same result on
  every PC. It can run headless, without drawing anything.
- **Same seed, same result:** every fight logs a replay hash. CI replays stored fights and fails if a hash
  changes without a balance change.
- **Bots:** three bots play whole runs headless: a simple one (buys the strongest unit it can), a good one
  (plays traits, saves for the Keep, uses Camp orders by enemy type) and a greedy one (Bank first). They run
  thousands of runs for the balance tests in section 13 (`tools/balance/balance.sh`); the unit tests play
  each balance test with a single run, so they always work.
- **One source of truth:** the game data is the source of every number. A CI check
  (`tools/review/gdd_numbers.py`) fails if a number in the marked tables of this document (buys, buildings,
  castle levels, traits) differs from the data.

```
game/                Godot project (res://)
  data/              units, traits, config, enemies, run (modifiers), boons, buildings, text (.tres, .json)
  src/core/          hex grid, whole-number math, PCG32, hash
  src/data/          resource types
  src/combat/        fight sim (no Node or scene code)
  src/run/           run state, shop pool, bots, balance tests
  src/night/         a night: prep, shop, fights, waves, why line
  src/castle/        buildings, buys, castle grounds
  src/hangout/       bond, hearts, Hang Out, evenings
  src/meta/          profile, run save, settings
  src/fight/         boss lines
  src/board/         board view, units, effects
  src/ui/            period UI kit, screens' widgets
  scenes/            screens
  art/               painted units, board, plates, UI
  tests/             GUT tests, stored fights
tools/               voice, castle kit, unit painting, writing check, GDD number check (review), balance
                     runs, build
reference/balance/   the balance table (all 28 units)
```

---

## 12. Making the content

- **Writing:** stories first, lines second. For each heroine: a story sheet (who she is, what she wants, what
  she's afraid of), then a five-heart arc, then the scenes, and only then the short lines cut from the scenes.
  The story sheets and arcs for the 8 heroines are in [`HEROINE_STORIES.md`](HEROINE_STORIES.md).
  Every piece follows [`WRITING_STYLE.md`](WRITING_STYLE.md): B2 words at most, normal English that flows,
  contractions, and a pause on its own line only when it's a real pause. Each heroine has to sound like
  herself: swap her name for another's, and if nothing feels wrong, it gets rewritten.
- **Writing per heroine:** 5 heart scenes, each with 1 or 2 marked favorite moments (a short part that still
  works on its own).
- **Short evenings:** one shared pool of 24 short texts (2-3 lines each) that work with any unit, with
  the name filled in.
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
| Run length | good bot, prep time counted (about 30 s a prep) | median run of 53 fights and 53 preps at ×1 speed under 100 min |
| Bond | good bot, a heroine on the board most nights | 30-40 bond a run |
| Gear wins | good bot, castle level 2 with the Armory, gear on vs off on the same seeds | gear adds 8-15 points of run wins |
| Gear pieces even | every carrier elite wears one piece, each piece in turn | run wins within 4 points of the middle piece |
| Gear use | good bot with gear | each piece is worn in 6-25% of the bots' placements |
| Full stack with gear | the Full stack plus Champion and five pieces | no more than ×1.75 team power |
| Gear gap | runs that took 0-1 vs 3 of the first three carrier elites | gear adds no more than 5 points more to one group than the other |

---

## 14. Build order

An ordered list. Each step is done when its check passes. There are no dates.

| Step | What | Done when |
|---|---|---|
| 1 | **Data and fight sim.** The 20 units and 7 traits from `reference/balance/` as `.tres` files; the headless fight sim; replay hashes in CI. | The sim gives the same fight results as the old balance data on 100 stored fights, and CI checks the hashes. |
| 2 | **One night, grey boxes.** Board, bench, shop, combine, sell, reroll, lock, team size, Upgrade Keep, 5 fights with generated waves, fight result. Controller and mouse. | You can play night 1 to the end with a controller only. |
| 3 | **The whole run.** 10 nights, enemy types, night modifiers, elites, bosses, castle health, a plain day screen with the 11 buildings and their buys, run end, Renown, saving. | The bots play 2,000 runs and the base game test (section 13) passes. |
| 4 | **The castle.** Castle grounds screen, castle levels, building levels with Renown, the difficulty row (Story, Normal, levels 1-5). | Every balance test in section 13 passes. |
| 5 | **Look slice.** The painted board, 3 painted units with poses and one spell, the dawn-on-the-wall screen, the castle grounds from the kit, the picked UI look. | Jorn signs off on screenshots of prep, fight and day. |
| 6 | **Tutorial.** The tutorial run and the build tutorial, with tips. | A new player gets from the title to run 1 without help (checked with outside testers). |
| 7 | **First playtest build.** Windows `.exe` with the look slice and the tutorial. | Jorn plays it. (No build goes to him before step 5 and step 6 are done: real board art, themed UI and a tutorial.) |
| 8 | **Heroines.** Bond, hearts, Gallery, talk scenes, Hang Out, Champion. Stories for all 8, written stories first; voices baked. | Every heroine has 5 hearts written and checked, and the heroine test passes. |
| 9 | **All art and sound.** Every unit (33 with the 1.0 traits), 4 enemy types with melee and ranged bodies, 3 bosses, every building, spell library, music and ambience. | No stand-in art or sound is left in a full run. |
| 10 | **1.0.** Settings, the adult content pack loader, polish, last balance pass, Windows build. | Every test in section 13 passes and Jorn plays a full run start to end. |

Builds for Jorn: at most one a day unless he asks.

---

## 15. From MVP to 1.0

Sections 1 to 14 describe the first full game. Its **MVP** is build order steps 1 to 7: the run, the castle,
the look slice and the tutorial, the smallest game that proves the fun and the one Jorn plays first. Steps 8 to
10 finish sections 8 to 10 on top of it (the heroines' stories, all art and sound, settings and the adult
pack). This section describes what 1.0 adds on top of all that, also built during steps 8 to 10.
Each part here replaces the matching MVP part when it's built, and keeps every rule above that it doesn't
name.

### Traits in 1.0

The MVP's seven traits (section 5) teach the idea with 20 units. In 1.0 the army grows to **33 units** and
**10 traits**: four big groups that go up to 6, and six roles that glue teams together. The same 33 units
come every run, all open from the start.

**Big groups** have a banner in their own color. They're who a unit fights for, and each one plays
differently: Royal Guard lasts, Flame burns, Wildwood dodges and Free Company gets stronger as the fight
goes on.

| Group | Turns on at | What it gives | Look |
|---|---|---|---|
| **Royal Guard** | 2 / 4 / 6 | Royal Guard get +15% / +30% / +45% health. **At 6:** your other units get +15% health too. | Royal blue and silver, a tower under a crown |
| **Order of the Flame** | 2 / 4 / 6 | Flame units' attacks burn for 15% / 30% / 45% of their attack each second, for 3 s. **At 6:** your other units' attacks burn for 15% too. | Ember orange and gold, a flame in a sun ring |
| **Wildwood** | 2 / 4 / 6 | Wildwood units dodge 15% / 25% / 35% of attacks. **At 6:** your other units dodge 10% too. | Forest green and silver, a leaf under a moon |
| **Free Company** | 2 / 4 / 6 | Each time an enemy falls, Free Company units deal +4% / +7% / +10% more damage this fight (up to 5 times). **At 6:** your other units get +4% each time too. | Black and gold, a coin with a sword through it |

Every 6 works the same way: the group gets its biggest number, and a smaller copy goes to the whole team.
Players learn that once. 6 is the top step; there's no step you can only reach with a Banner.

Wildwood is the MVP's Elven trait, renamed everywhere at once when 1.0 lands, so it never has two names. It
keeps its trait id in the data, so saves don't break. Free Company are sellswords who came for the pay and
stayed for the fight. Flame moves from the MVP's 3 / 5 to 2 / 4 / 6 like the other groups, so no step is
only one unit away from the next.

**Roles** have a plain iron shield, so "banner = who they fight for, shield = what they do" reads at a glance.

| Role | Turns on at | What it gives |
|---|---|---|
| Knight | 2 / 4 | Knights get +20 / +45 armor. |
| Archer | 2 / 4 | Each attack gives Archers +5% / +10% attack speed (up to 5 times). |
| Mage | 2 / 4 | Mage abilities hit and heal 20% / 50% harder. |
| Cleric | 2 / 3 | All your units start with a 100 / 220 shield for 6 s. Clerics heal 20% / 40% more. |
| **Rogue** (new) | 2 / 4 | Rogues land critical hits 20% / 40% more often. |
| **Duelist** (new) | 2 / 4 | Duelists heal for 15% / 30% of the damage they deal. |

Knight, Archer, Mage and Cleric keep their MVP numbers. Duelist healing counts as a heal, so Holy night
boosts it. Flame's spread burn is still a burn, so Rain halves it. A dodged attack doesn't hit, so it puts
no burn or other on-hit effect on the dodger.

**The 33 units.** The 20 MVP units keep their numbers. Seven of the eight cut units come back with their
table numbers (Vivienne stays cut), and six are new. Two heroines change groups: **Greta** joins Free Company
(she's its captain and keeps Archer and Knight), and **Kes** joins Wildwood (the scout who hates walls runs
with the forest folk). Every big group has at least one heroine.

| Cost | Royal Guard | Order of the Flame | Wildwood | Free Company |
|---|---|---|---|---|
| 1 | **Wren** (Archer), Nell (Archer), Hilde (Knight) | Tilly (Cleric), Tobin (Knight) | Lira (Archer), Ithil (Duelist) | Sable (Rogue), Bram (Duelist) |
| 2 | **Elodie** (Cleric), Magda (Knight) | Dario (Archer), Vesna (Rogue) | **Kes** (Archer, Mage), Thalia (Cleric, Mage), Sylvie (Mage) | Jory (Knight) |
| 3 | **Isolde** (Knight, Cleric), Agnes (Cleric) | **Maren** (Mage) | Kaelen (Rogue, Duelist) | **Greta** (Archer, Knight), Hedda (Cleric), Odette (Archer) |
| 4 | Roland (Knight) | **Sera** (Knight, Mage), Zara (Mage) | Nyssa (Archer) | Corin (Rogue, Duelist) |
| 5 | **Astrid** (Knight, Mage) | Celeste (Cleric) | Elowen (Mage) | Ulla (Duelist) |
| **Units** | 9 | 8 | 8 | 8 |

By cost that's 9 / 8 / 7 / 5 / 4. The new units are Bram (a farmhand turned sellsword), Jory (an old pikeman
for hire), Hedda (a field surgeon who charges double for arrows), Corin (a knife fighter who left Malgrave's
side), Elowen (warden of the Wildwood, an elf older than the castle) and Ulla (the grey-haired owner of the
Free Company, who still collects the pay herself). All are adults with stated ages. Their numbers come from
the stat rules in `reference/balance/` and are listed in
[`reference/balance/units_1_0.md`](../reference/balance/units_1_0.md).

Roles count 9 Knights, 8 Archers, 8 Mages, 7 Clerics, 4 Rogues and 5 Duelists. Wildwood has no Knights, so a
Wildwood team brings its tanks from another group.

**Trait rules in 1.0** (all data, checked by CI):

- Each different unit counts once. A unit has at most 3 traits.
- Every trait has at least two units costing 1 or 2, so it can start at Keep tier 1.
- No two traits share more than 5 units. (Greta's move is what makes Royal Guard and Knight pass.)
- A big group has at least 7 units, at least one at every cost, and its own 4- or 5-cost unit that's its
  best damage or its best tank, so a group never needs an outsider as its star.
- At most one added trait counts toward any one trait. A Banner can go on any trait, big groups included, so
  6 always needs at least 5 real members. A Banner only counts when the trait has a unit on the board.
- Trait text names tags (burn, heal, shield, ranged, melee, ability) the same way night modifiers do, and no
  trait names a night modifier. Modifiers stay the counter, never undone by a trait.

**Showing a 6.** When a group reaches 6 in prep, its row in the trait list opens into a full banner and a wax
seal stamps onto it. At the start of that fight a soft light in the group's color pulses under its units.
The first time each run, one heroine from that group says a short line (a caption if none is on the board),
and the why line can credit it: "The Flame burned through their front row." The trait list shows only traits
that are on or one unit away, with "1 more unit" on the next step, so it stays short with 8 units on the
board.

**Shop odds in 1.0.** More units means each one shows up less often, so 5-costs get a little help at the top
Keep tiers:

| Keep tier | 1-cost | 2-cost | 3-cost | 4-cost | 5-cost |
|---|---|---|---|---|---|
| 3 | 27 | 33 | 27 | 13 | 0 |
| 4 | 18 | 25 | 28 | 20 | 9 |

Tiers 1 and 2 and the copies per unit stay as in the MVP. A one-player shop never runs out of copies, so
finding six units of a group isn't the hard part: getting all six to 2 stars in 7-8 team slots is.

**Built in three parts**, each one tested before the next:

1. **Royal Guard and Flame go to 6** on the MVP's 20 units, plus the "showing a 6" moment. Data only, no new
   art.
2. **Wildwood:** Ithil, Sylvie, Kaelen and Nyssa come back, Elowen is new, and Kes moves.
3. **Free Company, Rogue and Duelist:** Sable, Vesna and Odette come back, Bram, Jory, Hedda, Corin and Ulla
   are new, and Greta moves.

New code is four effect hooks: the "enemy falls" stack, crit chance, heal from damage, and the spread copy of
a 6. Everything else is data.

**Balance tests for 1.0 traits** (same style as section 13):

| Test | Setup | Pass band |
|---|---|---|
| Groups fair | good bot forced into each big group | run wins within ±5 points of each other |
| No forced 6 | good bot | a 6 is on the final board in 40-70% of runs; the best board with no 6 wins within 8 points of the best 6 board |
| 6 vs best mix | capstone board vs best mixed board at team size 8, same stars | the capstone wins 52-60% |
| No early 6 | good bot, with Banner and Battle plan | no group's 6 turns on before night 4 in more than 10% of runs |
| Stars | good bot, 33 units vs the MVP's 20 | 2-stars by night 3 no more than 20% fewer; if it fails, lower wave budgets before adding copies |
| Star inside the group | each 6 board | the top damage dealer (or top tank for Royal Guard) is a member in 70%+ of fights |
| No dead unit | good bot, 2,000 runs | every unit is on the final board in 10-80% of runs |
| Full stack with traits | a 6 plus every power buy plus the best Help modifier | no more than ×1.6 team power |
| Dodge and crit caps | Wildwood 6 with Elowen's spell | no unit sits at the 80% cap for more than 2 s on average |
| Heroines in 1.0 | each heroine forced into the army, Greta and Kes in their new groups | run wins within ±5 points of the middle heroine |

### Night modifiers in 1.0

The MVP's eleven modifiers (section 5) teach the idea. In 1.0 the pool grows to 23, plus eight heroine nights,
and every modifier is one of three kinds you can tell apart at a glance:

| Kind | What it does | How it looks |
|---|---|---|
| **Help** | Good for you only. | Gold sun badge. Shown inside the castle on the day screen (lanterns, wagons). |
| **Twist** | Changes the fight for both sides. Good or bad depends on your board. | Blue split badge. Shown as weather over the sky and the field. |
| **Hurt** | Bad for you only. Every Hurt names its answer: a day buy or a way to place. | Red spiked badge. Shown as a siege prop in the tree line (ladders, drums, catapults). |

Color is never the only sign: each kind has its own badge shape. In code, Hurts are marked **mild** or
**heavy**, but players only ever see "Hurt".

**Which nights get what:**

| Night | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Modifiers | none | 1 | heavy Hurt + Twist | 1 | boss rule | 1 | 1 | heavy Hurt + Twist | 1 | boss rule |

- **Normal nights** roll one modifier: 40% Help, 35% Twist, 25% mild Hurt. On average a normal night is
  neither easier nor harder than a plain one.
- **Hard nights** (3 and 8) get one heavy Hurt and one Twist. The heavy Hurt shows on the run map from the
  start of the run, with no Watchtower needed, so you can plan your night buys around it for days. The Twist
  is what the Watchtower scouts. Two plain Hurts on one night are never rolled: a hard night is a named siege
  you prepare for, not a pile of bad luck.
- **Boss nights** (5 and 10) have no modifiers. The boss's rule is the twist.
- **Tonight is always shown, for free.** At dawn the day screen shows tonight's enemy type and modifiers. The
  Watchtower sells knowledge of the nights *ahead* (2, 4 or all of them).
- All modifiers for the run are rolled at the start from the run's seed, so what the Watchtower shows is
  always what you get.

**Pick rules** (all data, checked by CI):

- No modifier shows up twice in a run.
- Helps never roll on hard or boss nights. Heavy Hurts only roll on hard nights.
- A modifier never doubles up with the enemy type it's most like. Full moon never rolls with Raiders, Thick
  hides never with Brutes, Cutthroats never with Ambushers, and Watch fires only rolls with Ambushers.
- Gold modifiers (Payday, Bounty, Supply cart) only roll on nights 2-6, and none moves more than 10 gold in a
  night. No modifier touches shop odds, the copy pool, the number of shop slots, the Keep price, Savings or
  Interest.
- No Help does the same job as a building buy. A Help that touches a buy makes it cheaper or better, never
  free (Supply cart makes Camp orders cheaper; it doesn't give one away).
- Modifiers never count double in the elite fight. The elite fight doubles the enemy type rule only.
- A modifier that changes how many enemies come says where the budget goes (see Siege ladders, Horde and
  Veterans).
- Rules that change a price are written as a change ("half price", "1 night less"), so they stack with the
  difficulty levels instead of undoing them.
- Modifiers name **tags**, never traits: burn, heal, shield, ranged (range 4 or more), melee, ability. A Help
  never says "counts as one more trait unit".

**The 23 modifiers.** W is the hidden weight: how much harder the night gets, measured as "like giving the
enemy W% more budget" (minus means easier). Players never see it. The bots measure it (section 13), and the
pick rules use it to keep nights even.

| Modifier | Kind | Rule (as the tooltip reads) | Answer or use | W |
|---|---|---|---|---|
| **Clear sky** | Help | Your ranged units have 1 more range. | Pull your back row further back. | −3 |
| **Holy night** | Help | Your heals and shields are 25% stronger. | A good night for Holy water. | −5 |
| **Payday** | Help | You get 2 extra gold for every fight you win tonight. | Win now, upgrade the Keep tomorrow. | −6 |
| **Bounty** | Help | Beat tonight's elite for 8 extra gold. | Buy power tonight to cash in. | −4 |
| **Quiet camp** | Help | Night buys you make today wait 1 night less. | Spend today, so the buy is back for the hard night. | −2 |
| **Supply cart** | Help | Camp orders cost 4 less gold today. | A cheap Feast, Drill or Shield wall. | −3 |
| **Watch fires** | Help | Ambushers can't jump tonight. They start in their rows. | Only rolls on Ambusher nights. | −6 |
| **Fog** | Twist | Units with range 4 or more have 1 less range, on both sides. | Healers (range 2) keep their range; archers and mages lose a little. | +2 |
| **Rain** | Twist | Burns deal half damage, and enemy ranged units attack 10% slower. | Lean on your other units tonight. | 0 to +6 |
| **Frost** | Twist | Abilities cost 20% more mana, on both sides. | Units that hit often shine. | +1 |
| **Mud** | Twist | All units move 40% slower. | Ranged units get free shots; melee waits. | 0 |
| **Short night** | Twist | Final rush starts at 15 s, not 25 s. | Fast damage wins; slow tanks lose value. | 0 |
| **Horde** | Twist | Up to 4 more enemies than usual, each with fewer stars (same budget). | Area damage shines (Maren, Zara, Astrid). | 0 |
| **Veterans** | Twist | Fewer enemies, each one star higher (same budget). | Single-target damage shines (Greta, Sera). | 0 |
| **Full moon** | Hurt (mild) | Enemies attack 10% faster. | Shield wall. | +8 |
| **Thick hides** | Hurt (mild) | Enemies have 8% more health. | Boiling oil. | +7 |
| **Battering ram** | Hurt (mild) | Lost fights deal 2 more castle damage tonight. | Your castle health, not your board: play safe or buy power. | +4 * |
| **Cutthroats** | Hurt (mild) | In every fight, one enemy jumps your back row at the start. | Place a guard near your back row, or Holy water. | +5 |
| **Fire arrows** | Hurt (mild) | Enemy ranged attacks burn your units for 2 s. | Holy water, Feast. | +5 |
| **Siege ladders** | Hurt (heavy) | Every fight has one more enemy, and enemies get 10% more budget for it. | Battle plan. | +10 |
| **War drums** | Hurt (heavy) | Tonight's enemy type rule counts double in every fight, not only the elite. | The Camp order that beats tonight's enemy type is worth double. | +10 |
| **Blood moon** | Hurt (heavy) | Every fight has an elite, not only the 5th. | Feast and Holy water. | +11 |
| **Catapults** | Hurt (heavy) | Every 8 s a rock lands on a marked hex in your back two rows, for 8% of max health. | Spread out your back row; Holy water. | +9 |

\* Battering ram doesn't change fight wins, so it has a second weight for castle damage: about 4 health a
night.

**Heroine nights.** Eight nights that carry one heroine's mood, one for each heroine. The MVP already has
them (section 5): your advisor brings hers. At most one a run, only on normal nights (2, 4, 6, 7 or 9), and
shown ahead in her house color. They are Helps or Twists, never Hurts, and stay small (W between −3 and +3).
On the dawn after, she talks with you whether you won or lost and whether she fought, for +2 bond. A heroine
you don't own never makes the night worse. In 1.0 the talks become written stories, kept non-explicit; the
MVP uses her dawn line and a bond line.

| Heroine night | Kind | Rule |
|---|---|---|
| **Isolde's drill** | Help | If Isolde fights, your front row has 8 more armor tonight. |
| **Kes can't sit still** | Twist | If Kes fights, she attacks 25% faster but has 15% less health tonight. |
| **Greta's ledger** | Help | If Greta fights, you get 1 extra gold for every fight you win tonight. |
| **Maren's late candle** | Help | If Maren fights, your units start every fight with 10 mana. |
| **Elodie's rounds** | Help | If Elodie fights, your units have 5% more health tonight. |
| **Sera's big show** | Twist | If Sera fights, she hits 25% harder but has 25% less armor tonight. |
| **Wren holds the gate** | Help | If Wren fights, your back row starts every fight with a shield of 10% of its health. |
| **Astrid's winter court** | Twist | If Astrid fights, every unit on both sides attacks 10% slower tonight. |

**One choice: Read the signs.** A new Watchtower buy at level 3: for 6 gold, once a run, you roll a new
modifier for one normal night ahead. It can't change a hard night's heavy Hurt or a boss night. There are no
other modifier choices in 1.0 (Dares stay in section 16).

**How a new player meets them.** Runs 1 and 2 only use six: Fog, Rain, Clear sky, Holy night, Payday and
Siege ladders (so the first hard nights are Siege ladders plus Fog or Rain), plus your advisor's heroine
night. Castle level 2 adds the Twists and the other Helps, together with the Watchtower. Castle level 3 adds
the mild and heavy Hurts, together with the War Room, so every Hurt's answer can be built before the Hurt
shows up. A run never shows more than two modifiers marked **New**, and the first time you meet one, a
one-line tip explains it.

**Showing them.** Modifiers always sit in the same order on every screen: enemy type, then modifier 1, then
modifier 2. Each badge opens a "Tonight" panel with:

- the rule in one line;
- a **"For you"** line built from your own board, like "Kes, Greta and Wren lose 1 range" or "You have no
  burn units, so Rain changes nothing";
- the answer, when there is one.

Unit cards show numbers with tonight's modifiers already in them. After a lost fight, the why line names a
modifier only if it touched two or more of your units or more than 15% of the damage, and it always says what
to change. On the day screen, heroines' dawn lines react to the weather.

Weather effects never cover units, health bars or the ghost wave, never flash the whole screen, and have a
setting: full, light or off.

**Difficulty in 1.0.** Level 4's rule becomes "Enemies +5% stronger again, and the hard nights' Twist is a
mild Hurt instead". Hard nights still show two modifiers, so the screen never gets busier.

**Art and cost.** Every rule above is built from shared effects (stat change, range, mana, budget, burn,
jump, castle damage) and is small to make, except Catapults (needs a target marker and a hit effect). Art is
one badge per modifier, one sky or field layer per Twist, and one tree-line prop per Hurt.

**Balance tests for 1.0 modifiers** (same style as section 13):

| Test | Setup | Pass band |
|---|---|---|
| Modifier weight | good bot, each modifier alone, nights 2-9, 5,000 fights each | measured W within ±3 of the listed W |
| No dead modifier | same | every modifier moves fight wins by at least 2 points for at least one enemy type or board |
| No killer modifier | same | no single modifier moves normal-fight wins by more than 10 points |
| Normal nights even | good bot, 2,000 runs | average W of normal nights between −2 and +2 |
| Hard nights | good bot, 2,000 runs | 55-65% of hard-night fights won (normal nights about 70%). If it's higher, add enemy budget, not a second Hurt. |
| Elite under heavy Hurts | good bot, fight 5 under each heavy Hurt | 35-50% won |
| Answers work | good bot buys the named answer | it gives back 60-110% of the Hurt's W |
| Trait fairness | each trait at its top step, worst modifier for it | costs no more than 12 points of fight wins |
| Watchtower | good bot, Watchtower level 3 vs none, full castle | +3 to +8 points of run wins |
| Gold model | good bot, full castle, all gold modifiers on | median run gold within 400 ± 30; the gold split test still passes |
| Difficulty mix | the tests above at difficulty 0 and 4 | all still pass |

### Gear in 1.0

1.0 has 12 pieces, three per enemy type. **Temper** is an Armory level 3 power buy that takes the place of the
Banner's third copy: 10 gold, once a run, and one piece gets a better number. A piece a heroine has worn for
three nights takes her name ("Greta's hooked axe") with no extra power, she gets a dawn line or two about it,
and the run end's "How the run went" says where each piece was taken and who carried it. Bosses never carry
gear, pieces never take notches, and keepsakes from romance are never gear. If late runs feel flat in
playtests, a sixth carrier on night 9 is the first number to try.

---

## 16. After 1.0

Ideas that stay out of 1.0 so the core can prove itself first: Barricade (put two blocks on the board for a
night), risk buys (Wager at the Bank, Dare at the Watchtower), a +1 team size run buy, more enemy types and bosses, a weekly seeded run, and for traits: a step at 8
for the big groups, a fifth group (Greywall Militia, the town under the wall), and two more roles (Hunter:
more damage to elites and bosses; Herald: start with more mana).
