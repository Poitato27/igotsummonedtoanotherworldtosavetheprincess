# Where does the game live? Look directions

Goal: pick one place for the fight, one for the day, and one render style, so the game looks like one world.
Concept sheets for every option: `staging/look/sheets/` (made by `staging/look/look_jobs.py`).

## What is wrong now

From the current build (sneak-peek-real-models):
- The board floats in a dark void. There is no place, so there is no mood.
- Day (bright low-poly castle) and night (grey box board) look like two different games.
- The 3D units are small, dark and muddy. The characters, our selling point, are not visible on the board.
- Flat light, no textures, UI panels are plain boxes.

The fix is not better models first. It is a place, a light plan and one style for board and portraits.

## Two choices

### Choice 1: the place

| | A. War Table | B. Courtyard | C. Before the Walls |
|---|---|---|---|
| Fight | The lord's war table at night. The map is the board, units are painted miniatures that come alive. | The castle's inner courtyard. Hex flagstones are the board. Raiders break in at the gate. | A field outside the castle. Your wall and gate rise behind your bench, raiders come out of the forest. |
| Day | Same room in morning sun. A carved model of the castle on the table; buildings are pieces you add. Companions walk in to talk. | Same courtyard by day, seen from higher up. The buildings around the yard are the ones you upgrade. | Inside the walls: a separate castle view (painted hub or castle island). |
| Ties day and night | Very strong (one room) | Very strong (one place, your buildings visible during fights) | Weak (two places) |
| Night Effects | Candle and window light only | Weather on the yard: rain, snow, fog, red moon | Weather, best of the three |
| Cost | Lowest: 1 room, simple minis | Medium: 1 big place with building levels | Highest: 2 places |
| Risk | Less siege drama; minis are small, so characters live in cards and portraits | Busy floor can hurt board reading; needs care | The castle is only a backdrop |

### Choice 2: the render style

| | 1. Painted 2D | 2. HD-2D | 3. Toon 3D (current path) | 4. Storybook ink |
|---|---|---|---|---|
| What | Painted background, 2D anime units (sprites or cut-out puppets) | Simple 3D place with good light, 2D anime sprite units standing in it | 3D place and 3D rigged units | Ink and watercolor on parchment |
| Fits our art pipeline | Best: Illustrious does this already | Very good: units are 2D from the same art | Weak: TRELLIS models need heavy Blender work per unit | OK, but clashes with anime portraits |
| Characters on the board | Look exactly like their portraits | Look like their portraits | Need 28 good models + rigs | Look like drawings |
| Solo-dev cost | Low to medium (animation frames are the cost) | Medium | High (28+ models, rigs, 7 anims each) | Low |
| Camera | Fixed | Fixed or small moves | Free | Fixed |

## The day / meta hub options

| Hub | What | Pairs with |
|---|---|---|
| War room by day | Desk, map, castle model, companions visit. Cozy, VN feel. | A |
| Courtyard by day | Same yard as the fight, lit by day, buildings around it. | B |
| Castle island | Whole castle from above, like a city builder. | C |
| Hub panorama | A wide 2D painted strip of the castle, click a building to visit (like a 2D hub town). | C or 1 |

## What the concept sheets showed (17 Dec, 215 images)

- **The place matters more than the render style.** All three places already feel like a game, far more than the
  current void. Z-Image barely changed between the 4 style words, so style is a separate, later test.
- **War Table** is the most charming and the most "board game". It explains why there is a hex grid.
- **Courtyard** gives the most "castle under attack" feeling, and the day version (same yard, by day, market and
  training dummies) ties the two halves together best.
- **Field** reads clean (big open grass, glowing hexes) but the castle is only a backdrop, and the day needs a
  second place.
- **At board size every unit is a 40-60 px token.** In every picture the heroines stop being characters. So the
  characters must live in what is big on screen: shop cards, the unit card, the bench, the dawn chats. Board units
  must look like their portraits (same colors, same silhouette), which favors 2D sprites or standees made from the
  Illustrious art over 3D models.
- **Illustrious characters are the strongest art we have** (Isolde's LoRA holds well). The look should be built
  around them, not around the 3D pipeline.

## Recommendation

1. **Courtyard + HD-2D** (first pick). The fight is in the castle yard at night; the day is the same yard by day,
   seen higher, with your buildings around it. Simple 3D yard with strong light and weather for Night Effects.
   Units are 2D anime sprites cut from the Illustrious art, standing in the 3D yard. Characters on the board look
   like their portraits.
2. **War Table + illustrated standees** (cheapest). One room. Units are painted cardboard-style standees of the
   Illustrious art on the map, so 1 image per unit (plus a few pose frames). Day is the same room by morning, with
   the castle model on the table.

Both drop the 28 rigged 3D models (TRELLIS + Blender per unit), which is the biggest cost and the weakest art today.
**GDD change when picked:** section 9 "Art and voice pipeline", the lines "The fight board is 3D" and "Units are 3D
models", plus the v1.7 header and D80 in section 12. New text follows the pick.

## Next round (after the pick)

- 3D-light test of the picked place in Godot: one yard or table, the camera, 7x4 hexes, night light.
- 3-4 units as sprites or standees from the existing Illustrious art, side by side at real board size.
- Mock screenshots (prep, fight, day) at 1280x800 with the HUD, to judge readability before any code.

## Jorn's pick (17 Dec)

**Fight: the field before the walls. Day: the painted castle hub** (the `day_hub_panorama` paint look, which came out
as an isometric painted view of the castle yard). Round 2 sheets: `staging/look/sheets/r2_*.jpg`.

What round 2 showed:
- **2D sprite units at about 130 px tall read well** on the painted field at 1280x800 (`r2_mock`). 95 px is
  too small for the heroines to read. Cards at the bottom carry the faces.
- The field must be **painted empty**. Plates with painted soldiers compete with the real units.
- **Camera problem:** in every picture the castle is in front of the camera, so it looks like we attack it. Fix for
  round 3: your wall along the bottom of the screen (the bench stands at its foot), the forest at the top, where the
  raiders come from.
- Night Effects work as repaints of one field: clear, storm, snow, fog, holy, red moon (`r2_field_night`).
- The hub works from morning to night and empty to built (`r2_hub`). Buildings must become separate layers so each
  one can show level 0/1/2.

## GDD v1.8 text (section 9, replaces the "fight board is 3D" and "Units are 3D models" bullets)

- **The fight is on the field outside the castle, at night.** One painted 2D background per Night Effect (clear,
  storm, snow, fog, holy, red moon) from one base. Your wall runs along the bottom of the screen and the bench stands
  at its foot; the raiders come from the forest at the top. The hex grid (1 hex = 1 m) is drawn over it by the game.
  Fixed camera.
- **Units are 2D sprites** cut out from the Illustrious art, about 130 px tall at 1280x800, with frames for idle,
  attack, cast, hit and die. Enemies use shared sprites with color tints; the 3 bosses get their own. No 3D unit
  models.
- **The day is the castle hub:** a painted isometric view of the castle yard. Each building is its own layer, painted
  at level 0, 1 and 2. Lighting goes from dawn to dusk over the day.
- Section 12: D80 becomes "No build goes to Jorn until it has the painted field, sprite units, a proper UI and a
  tutorial."
