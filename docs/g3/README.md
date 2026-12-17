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

## Part 2: relics, last night's units, Bounty pennant

- **Relics for 1.0 (11)**: Rank and File replaces Whetstones as a run-1 relic (Whetstones stays in data, `enabled = false`).
  New: Crest (*buy*, two-step pick like War Drums: a trait with 4+ units in your 20 gets +1 every night and never
  rolls as a Night Effect), Field Medic (a Cleric's first heal cast in a fight ×2), Iron Wall (front row takes 10%
  less damage). Battle Standard's highest-cost unit gets +10% more health (ties: first hex). All % relics stay
  inside the +30% limit. Relics 9-11 cost 15 Unlock Points each (tree: Castle Works 440 + relics 105 + perks 100).
- **Relic offer (from run 2)**: 1 *buy* relic (Hiring Sergeant, Fletchers' Guild, Crest) if one can show, then fresh
  relics with max 1 of relics 1-4 while 2+ relics 5-11 can show, then relics 1-4, then passed relics
  (`RunState.relics_passed`, saved). Fewer than the offer size: shows all that can. None: +5 gold
  ("No new relic tonight", `DayConfig.empty_relic_gold`), on the night-end banner and the "Run saved" card.
- **Last night's units**: the first shop of nights 2-4 swaps slots 4-5 for 2 units from last night's final field
  (no partner, copies left, shop odds above 0). Own random stream (`RngStreams.Stream.LAST_NIGHT`), so slots 1-3
  never move. Cards wear a linen "Back" tag.
- **Bounty pennant**: "Bounty · off / on" under the castle shield in the big fight's prep (run 4+, nights 1-3).
  Up from the front row reaches it, and it is a 4th stop in the zone cycle on that prep; A or a click flips it.
  The old B toggle on the result banner is gone.

Sanity sims (B2, 1,000 runs each, `data/p2_*.csv`): run 3 with Castle Works off: run wins 56.3%, fights 83.0%,
bosses 61.0%, D37 4.8%. Run 5, full meta (all Castle Works + relics 5-11) with Bounty at castle 25+: run wins
91.7%, bosses 68.7%. Nothing broken. Note for the tuning pass after Jorn plays: full meta on Normal is now above
the 75-85% target (G1 was 80.2% without relics 9-11 and Bounty), so higher levels carry the challenge.

## Part 3: Roll of Arms, Castle Works toggle, per-partner climb

- **Roll of Arms** (was "Unlocks"): Castle Works ranks, then relics, then starting perks, each row with its price and
  "can buy" / "need N more". Still a list page; the shield-per-rank look comes with the look track.
- **Castle Works: All / Off** on the start menu. A win with them off gets a "Bare" mark (`Profile.bare_wins`,
  "partner:level"). Bare only counts when you own at least one rank.
- **Per-partner climb** (`MetaRules.max_open_difficulty(meta, profile, partner)`): her first Normal win opens
  Level 1 with her; beating Level N opens N+1 for her; a partner you never climbed with may start up to 2 below your
  best level with anyone. The partner row's help line shows "Best: Level 2 · Next: Reroll ◉3".
- Run-end next buy ("Next: Walls 2, 80 points" / "Can buy: …") was already in; it now covers relics 9-11 too.
- Not built (GDD cut order item 3): hub props for Castle Works. The hub is one painting for now.

## Part 4a: Assist

- **Assist** replaces Easy (GDD §6). On the start menu: an Assist preset row (Off / Story / Story+) and one row each
  for castle health (+0/+20/+40), enemy strength (100/85/70/55%) and retry a lost night (Off / Once / Every night).
  Story = +40, 70%, once. Story+ = +40, 55%, every night. Any Assist puts the run on Normal, points ×1.0, no Best
  win, run end says "Assisted" (`RunState.assisted()`, `set_assist`; `easy` mirrors it for old code).
- **Night retry**: Start Night keeps the run as it is (`RunState.dawn_save`). When the castle falls and Assist allows
  it, the run goes back to that night's start (same gold, coffers, castle, bonds, Night Effect and waves) and the
  night end banner offers "Play the night again". The sim bots retry too.
- Not built yet: changing Assist at a dawn from the pause menu, and the "Next run with Story help?" offer (part 5).

Sanity sim (B2, run 1, Story, 600 runs, `data/p4_story_run1.csv`): run wins 96.0% (GDD: Story ≥ 75% on run 1).

## Part 4b: her asks and the fierce cut-in

- **Her ask** (`AskRules`, from run 3, `RunFeatures.asks_from`): each night your partner asks one of 5 templates
  (her row: front for melee, back for ranged; her + 2 other units of her Heart 3 trait; she still standing; tonight's
  big fight with her standing; no lost fight before Midnight). Max 4 a run, never the same twice, own random stream
  (`ASKS`); template 2 only rolls if your company has 2 other units of her trait. Checked after each fight from the
  results (`FightResult.partner_alive`, `NightState.fight_partner_rows`, `fight_boards`). Done = +5 bond (inside the
  cap) and "♥ She saw that." on the result. Shown on the night card, the Tonight panel, and the dawn info.
- From run 3 the partner gets +1 bond per win (not +2), `DayConfig.partner_bond_per_win_late`.
- **Cut-in**: her first cast in a fight slides in a crop of her card art for 0.5 s (0.3 s at ×2). Fierce face only.
- Not built: the signature ask per partner (GDD cut order item 1). D22 sims (B2-bond) wait for the tuning pass.

## Part 5: flow and controls

- **Skip to result** (run 2+): hold R2 in a fight; the sim finishes at once (same seed, same result) and the result
  shows with bond and ask progress. Off on boss fights unless Assist is on (stand-in for "a boss you meet for the
  first time").
- **Formation memory**: in the first prep of nights 2-4, auto-place first tries a free hex where last night's final
  field had a unit of the same role group (Knight / melee Royal Guard / other melee / ranged), nearest cost first.
- **Final rush display**: the Night ribbon reads "Final rush: all hits +50%" from tick 500.
- **Held Strong badge** (`RunState.run_badge()`): a won run with the castle Strong at every dawn; else Bare, Assisted.
- **Story help offer**: a lost run on runs 1-3 before your first win shows "X Next run with Story help?" on the run
  end; taking it starts the next run's menu on Story (`Profile.story_next`).
- **Reading-time rule** (`ReadingTime`): the fight result stays max(2 s win / 3.5 s loss, 1 s + 0.3 s × words).
- **Prep autosave**: the night saves after every prep action that changed something.
- Already in from M3: hold time setting (300-1000 ms), press-twice mode, key remap (Controls page).
- Not built: the Line display time setting, the "first-time boss" memory for skip, changing Assist at a dawn.

## Playable slice: painted look

Jorn's playtest bar: painted field, Heraldry UI, tutorial. This part puts the mock art (branch `visual/concept-look`)
into the game. `UnitModel.painted` (on by default) switches the whole game to the painted look.

- **Field**: painted plate behind the board (`art/field/plate_clear.jpg`, night 2+ `plate_moon.jpg`), fixed camera,
  thin linen hex outlines, bench slots.
- **Units**: flat paintings that face the camera (`art/units2d/<id>.png`). All 20 units in the run pool have a
  painting. A unit without one (the cut units) shows a heraldic shield token in its trait color with its short
  name. Enemies: a boss uses its own painting (`<boss id>.png`), the others use their enemy type's painting
  (`_enemy_<type>.png`), else the shared `_enemy.png` tinted. Small moves: bob, lunge, hit flash, fade.
- **HUD (Heraldry)**: castle shield top right, purse and level at the bottom left, shop cards with card art or a
  token, linen pennant buttons, one red wax seal = Start Fight. Fonts: Grenze Gotisch titles, Alegreya Sans body.
- **Day**: the painted hub behind the day shop with your partner's painting (`Castle3D` painted mode).

PC art queue (17 Dec): paintings for the other 9 player units, the 4 enemy types and the 3 bosses, and their card
art, in look C (Jorn's pick from 13 looks; scripts and look sheets in `staging/units2d/`).

![prep](img/slice_prep.jpg)
![fight](img/slice_fight.jpg)
![tutorial](img/slice_tutorial.jpg)
![day](img/slice_day.jpg)
