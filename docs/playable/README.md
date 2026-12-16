# Playable build: 3D board, real UI, tutorial

Jorn's bar for the first build he plays: **3D models, proper UI elements and a tutorial level** that guides a
playtester through the game. This milestone adds all three on top of M2a (one full night with the shop).

| | |
|---|---|
| ![Start menu](img/01_start_menu.png) | ![Tutorial](img/03_tutorial_welcome.png) |
| ![Prep](img/06_prep_board.png) | ![Fight](img/08_fight_mid.png) |
| ![Combine](img/11_combined_2star.png) | ![Bench step](img/12_tutorial_bench.png) |

## What is new

**3D board (`scenes/night/board_3d.gd`).** A hex board like TFT: your half near the camera, the enemy half
far away, the bench in front, walls and torches around it. The camera sits high behind your side.
Units walk, attack, cast, flinch, die and cheer. Arrows and spell bolts fly, and spells flash.
Health and mana bars, star pips, the partner ♥ and the elite "!" are drawn over the models
(`board_overlay.gd`). The mouse picks hexes and bench slots on the 3D board.

**Unit models (`scripts/presentation/unit_model.gd`).** Each unit loads its real model from
`art/units3d/<id>/<id>.glb` as soon as the file exists. Until then it gets a stand-in made of simple shapes,
with a prop for its role (sword and shield, bow, staff, daggers), a crown band for Royal Guard, horned
helmets for enemies, and the same animation names as a real model. The contract for real models
(format, size, rig, animations, budget) is in **[docs/pipelines/unit-models.md](../pipelines/unit-models.md)**.
Check a model with:

```
godot --headless --path . -s tools/art/check_unit_model.gd -- art/units3d/<id>/<id>.glb
```

**Themed UI (`scripts/presentation/ui_theme.gd`, `scenes/night/shop_bar.gd`).**
- Fonts: Cinzel for headings, Alegreya Sans for text (both OFL, `art/fonts/`).
- 24 icons drawn as SVG (`art/ui/drawn/icons/`, made by `tools/art/ui_icons.py`): gold, castle, level,
  reroll, lock, star, skull, moon, partner heart, elite, and one per trait.
- TFT-style HUD:
  - Top left: castle health bar.
  - Top: a stage bar with one pip per fight (won, lost, now, the big fight as a skull, the moon for Midnight).
  - Left: the trait list with icons and steps.
  - Right: the info panel.
  - Bottom: the shop bar with level, Level Up, Reroll, 5 unit cards with a 3D picture of the unit, gold and Lock.
- Every button works with the mouse as well as the controller.
- Menus (start, pause, Settings) are themed panels with rows you can click. ◀ ▶ change a value.

**Tutorial (`scenes/night/tutorial.gd`).** "Tutorial (start here)" is the first row of the start menu. It plays
a fixed night 1 (same units and shops every time) with a guide box at the top. The guide has 18 steps:

1. Welcome.
2. Meet your partner.
3. Buy Hilde.
4. Buy a second Hilde.
5. What traits do.
6. Buy Nell (she goes to the bench).
7. Moving units.
8. The next wave; hold Ready.
9. After the fight: gold and castle health.
10. Buy the third Hilde: she becomes a 2★ unit.
11. What 2★ means.
12. Move Nell from the bench to the board.
13. Level Up.
14. Reroll.
15. Buy and fight on your own.
16. Selling and lock.
17. The Midnight Bonus.
18. The big fight.

While a step waits for something, other actions are blocked and a short hint says what to do. A yellow
arrow or a glowing frame points at the card, button or unit. The first 3 fights are gentle (45%, 55% and
60% of the normal wave), so a new player wins them; a test checks this. After the guide the night goes on
as normal.

## Controls

The same as M2a ([docs/m2a/README.md](../m2a/README.md)). Also with the mouse:
- Hover a hex, a bench slot or a shop card to point at it.
- Left click to buy, pick up or place. Right click puts a unit back.
- Click Reroll, Level Up and Lock in the shop bar.
- Click the guide box to go to the next step.

## Tests and pictures

```
GODOT=godot tests/run_tests.sh      # 156 tests; tests/unit/test_playable.gd covers this milestone
xvfb-run -a -s "-screen 0 1280x800x24" godot --path . --rendering-driver opengl3 --resolution 1280x800 -s tools/dev/screens.gd -- out=docs/playable/img
```

## Choices made

- **Stand-ins in code, not files.** No unit waits on art: a dropped-in `.glb` replaces the stand-in with no
  data change. The art pipeline on the dev PC makes the real models (concept → klein studio shot →
  TRELLIS.2 → Blender cleanup and rig → `.glb`).
- **Units are drawn at 1.3× their file size**, so they read well from the TFT camera. The files stay at real
  size (1.6–1.9 m).
- **The bench stays visible in fights**, like TFT.
- **The tutorial is not saved.** Quitting it and choosing it again starts it over.
- **Camera:** fixed (no zoom or turn yet). It shows the whole board and bench above the shop bar on
  1280×800. Steam Deck is the reference.

Proposed GDD text: [gdd-changes.md](gdd-changes.md).
