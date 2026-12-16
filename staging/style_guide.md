# Style guide (draft, batch 1)

The one-page reference for every image in the game. The rules live in `tools/art/style.toml` and
`docs/pipelines/art-direction.md`; this page shows them. Sheet: `staging/style_guide.jpg`.

## Look

- Medieval fantasy, painterly anime illustration, soft cel shading, clean lineart (WAI-Illustrious).
- Two moods from one palette: **day** = warm sunlight on limestone and red roofs (the castle you manage);
  **night** = cool moonlight with warm torch and fire accents (the fights).
- The player's colour is **crown blue** on banners and tabards. Gold is trim only. Enemies use red banners and
  darker stone.

## Palette

| Name | Hex | Use |
|---|---|---|
| Limestone | `#b9ae9c` | walls, towers |
| Dark stone | `#7d7468` | plinths, bands, shadows |
| Wood | `#7a5233` | doors, scaffolds, stalls |
| Royal red | `#a8473a` | roofs |
| Slate | `#4f5a6b` | upgraded roofs, bell towers |
| Iron | `#3d4048` | bars, spikes, hinges |
| Crown blue | `#2f4f9e` | the player's banners and tabards |
| Gold | `#d9a640` | trim only |
| Fire glow | `#ffb347` | torches, braziers, lit windows |
| Enemy red | `#9e2f36` | enemy banners |

## Characters

- Every character is an adult with adult face and proportions (`mature female` / `mature male`, ages 21+ for
  companions). The guard in `gen.py` refuses minor-coded words; review still checks every image.
- Full body on white for concepts; cowboy shot on white for portraits; identical framing for every unit so the
  cut-outs line up.
- One silhouette idea per unit (a weapon or prop that reads at token size): spear, round shield, lantern staff,
  censer, twin daggers.
- Romance options: one strong colour each, so they read apart on the board:
  Knight-Commander silver/blue, Court Mage crimson, Mercenary Captain brown/steel, Royal Physician white/blue,
  Flame Spellblade red/gold, Gate Warden dark blue, Wildfire Scout green/orange, Winter Duchess silver/ice blue.

## Buildings

- Built in Blender from one fixed camera (orthographic, 35 degrees, 96 px/m), then painted over at denoise 0.3.
- Chunky shapes, few small parts. Damage reads at a glance: missing merlons, torn banners, rubble.

## What batch 1 showed (notes for the review)

- The `concept` recipe's `sketch sheet` prefix adds small sketch heads around buildings. Fine for concepts; use
  `studio_ref` or a cleaner prefix for Blender inputs.
- "crown emblem" in a prompt tends to put crowns on heads. Say "gold crown emblem on the tabard" or drop it.
- Night Blender renders are dark and very blue; the paintover lifts them. If they still read too dark on the
  board, raise the night fill in `render_sprites.py` `LIGHTS` (affects every sprite: re-render all).
