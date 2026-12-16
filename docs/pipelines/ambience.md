# Ambience: images that make the game feel alive

A static painting reads as a menu. Three cheap things make a scene feel inhabited, all from one approved
background, without animation work:

1. **Time passes.** The same background at dawn, day, dusk, night and siege night, crossfaded as the day phase
   ends and the night begins. The composition never moves, so the crossfade looks like light changing.
2. **Weather follows the omen.** Fog on the Moor gets fog, Thunderstorm gets storm, Blood Moon a red moon.
   The omen card says it; the castle shows it.
3. **Small things move.** Banners and trees sway, torches and windows flicker, water shimmers. A hand-painted
   mask tells a shader where; a few particles (embers, dust, rain) go on top.

Plus **flavour art** for omen, Twist, event and trophy cards (`gen.py card`), and the companions' expressions,
blinks and lip flap (characters.md, voice.md).

## Backgrounds in every light

```
PY tools\art\gen.py background castle_courtyard "castle courtyard, keep, stone walls, wooden scaffolding, market stalls, banners, well, cobblestones, daytime" --n 8
PY tools\art\contact_sheet.py E:\AI\out\princess\background\castle_courtyard
PY tools\art\edit.py E:\AI\out\princess\background\castle_courtyard\castle_courtyard_90210_final.png time_of_day --n 2
PY tools\art\edit.py E:\AI\out\princess\background\castle_courtyard\castle_courtyard_90210_final.png weather --only fog,storm,rain --n 2
```

- Generate the base **by day** (most readable), then derive the others with `edit.py`. klein keeps the
  composition; check every variant against the base in the contact sheet: a moved tower or a new window breaks
  the crossfade. Reject and re-roll the seed.
- Edit from the `_final.png` (2560 x 1600). klein works at up to 2.5 megapixels; `edit.py` scales every
  result back to exactly the source's size, so variants overlay the base pixel for pixel.
- Backgrounds the game needs (from the GDD): castle day view (the ledger screen), night battlefield in front of
  the gate (the board's backdrop), dawn omen reveal, run end (won, lost), main menu, Gallery. Plus one per
  enemy faction's siege camp for the night start, if the board backdrop needs variety.

## The motion mask

One RGBA PNG per background, same size:

| Channel | Moves | Paint it on |
|---|---|---|
| R | sway | banners, flags, tree crowns, washing lines, smoke columns (more at the top) |
| G | flicker | torches, braziers, lit windows, candles (stronger at night) |
| B | shimmer | water, moat, heat haze above fires |
| A | | leave at 255 |

Start it from the night variant, which finds the lights for you, then paint R and B by hand (Krita: one layer
per channel, soft brush, export as PNG):

```
PY tools\art\make_motion_mask.py <night variant>.png art\backgrounds\castle_courtyard\motion_mask.png
```

Keep moving areas small (under 5% of the picture each). Motion is a garnish: if you notice it, it is too much.

## In the game

`scripts/presentation/alive_background.gd` (class `AliveBackground`, a `TextureRect`) and
`art/shaders/alive_background.gdshader`:

1. Add an `AliveBackground` node; set `times` = `{"dawn": ..., "day": ..., "dusk": ..., "night": ..., "siege_night": ...}`,
   `motion_mask`, `start_time = "day"`.
2. On End day: `background.set_time_of_day("dusk", 1.5)`, then `"night"` at night start. Dawn of the next day:
   `"dawn"`. Weather: put the weather variant in `times` under its own key (`"fog"`) and crossfade to it.
3. Settings > Reduced motion (GDD §10): `background.set_reduced_motion(true)` stops sway, flicker and shimmer;
   time-of-day crossfades stay (they are slow).
4. Particles on top as `GPUParticles2D`: embers above braziers at night, dust motes in daylight, rain and snow
   for weather omens. Turn them off with reduced motion too.

It is presentation only: nothing in it touches the CombatSim, so seeds and replays are unaffected.

## Card flavour art

```
PY tools\art\gen.py card omen_blood_moon "huge blood red full moon over castle towers, crimson night sky, ravens" --n 6
PY tools\art\gen.py card event_old_friend "travelling knight at the castle gate at dawn, horse, lantern, warm welcome" --n 6
```

No text in the images: card titles and rules are UI text (string table, GDD §10 Language). 4:3 framing leaves
room for the card frame.
