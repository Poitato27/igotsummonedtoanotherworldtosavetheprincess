# G3: core systems

Jorn (17 Dec): no fine-tuning in G3. Build the systems, run quick sanity sims only (nothing badly broken).

## Part 1: fight and run rules

- **Castle states** (`CastleState.state_of`): Strong 75%+, Damaged, Breached 37% or less (rounded down).
  Set at night end, before Chapel healing (`RunState.dawn_state`, saved). Shown on the dawn card.
- **Breach** (`DayState.breached()`): first Heal that day ◉3 for +8; partner Rested for free all day.
- **Boss rules** (`UnitData.boss_rule`, `FightSetup.boss_rules`, `CombatSim._boss_rules`):
  Brannoc's Ram Charge (tick 200: starting front row takes 2 × his attack, stun 1 s),
  Vex's Night Jump (tick 60: lands next to your highest-cost unit and targets it),
  Malgrave's Dark Shield (every 160 ticks: his lowest-health unit gets 15% of his max health as a shield, 4 s).
  Level 4: Malgrave also uses the rule of the night-2 boss you did not meet (`NightOptions.boss_double_rule`).
  Numbers in `EconomyConfig` (boss_*).
- **Elites ×2** (`UnitPlacement.rule_x`): every number of tonight's enemy-type rule counts twice; Ambusher
  elites hit double for 1 s after the jump. Run 1 night 1: ×1.

Sanity sim (B2, run 3, Castle Works off, 1,000 runs, `data/p1_run3.csv`): run wins 53.3%, fights 83.4%,
bosses beaten 60.2%, D37 4.1%. Nothing broken.

## Playable slice: painted look

Jorn's playtest bar: painted field, Heraldry UI, tutorial. This part puts the mock art (branch `visual/concept-look`)
into the game. `UnitModel.painted` (on by default) switches the whole game to the painted look.

- **Field**: painted plate behind the board (`art/field/plate_clear.jpg`, night 2+ `plate_moon.jpg`), fixed camera,
  thin linen hex outlines, bench slots.
- **Units**: flat paintings that face the camera (`art/units2d/<id>.png`). 11 units have a painting now
  (the 8 heroines + Elven Ranger, Pyromancer, Royal Champion). The rest show a heraldic shield token in their
  trait color with their short name. Enemies share one painting, tinted. Small moves: bob, lunge, hit flash, fade.
- **HUD (Heraldry)**: castle shield top right, purse and level at the bottom left, shop cards with card art or a
  token, linen pennant buttons, one red wax seal = Start Fight. Fonts: Grenze Gotisch titles, Alegreya Sans body.
- **Day**: the painted hub behind the day shop with your partner's painting (`Castle3D` painted mode).

Still stand-ins (needs Jorn's PC art queue): paintings for the other 9 player units, the 4 enemy types and 3 bosses,
and card art for the non-heroine cards.

![prep](img/slice_prep.jpg)
![fight](img/slice_fight.jpg)
![tutorial](img/slice_tutorial.jpg)
![day](img/slice_day.jpg)
