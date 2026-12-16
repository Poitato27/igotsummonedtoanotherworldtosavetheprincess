# 3D unit models: format, size, rig, animations, import

The fight board is 3D, with a camera like TFT. Every unit on it (yours, enemies, elites, bosses, the partner)
is a 3D model. This page is the contract between the art pipeline on the dev PC and the game.
Until a unit has a real model, the game builds a simple **stand-in** for it in code
(`scripts/presentation/unit_model.gd`), so nothing waits on art.

## The pipeline (dev PC)

| Step | What | Tool |
|---|---|---|
| 1 | Concept: front three-quarter view, full body, plain background, A-pose or relaxed | ComfyUI Illustrious (`gen.py`), same unit tags + seed as the portrait |
| 2 | Clean studio shot from the concept (flat light, no shadows) | FLUX.2 klein (`edit.py`) |
| 3 | 3D template from the studio shot | TRELLIS.2 (`template3d.py`) |
| 4 | Clean model: retopo or decimate to budget, fix hands and face, flat-paint or re-bake the texture with no light in it | Blender |
| 5 | Rig with the humanoid bone names below, add the 7 animations | Blender (Rigify or plain armature) or Mixamo + rename |
| 6 | Export `.glb` to `art/units3d/<unit_id>/<unit_id>.glb` | Blender glTF exporter |
| 7 | Check it | `godot --headless --path . -s tools/art/check_unit_model.gd -- art/units3d/<unit_id>/<unit_id>.glb` |
| 8 | Review (6 questions, `docs/pipelines/provenance.md`) and add it to `art/provenance.json` | `check_art.py` |

TRELLIS.2 output is lumpy and has light baked into it. Step 4 is where a person makes it game-ready, the
same way the buildings go from template to Blender build script.

## File

- **glTF 2.0 binary (`.glb`)**, textures embedded. One file per unit: `art/units3d/<unit_id>/<unit_id>.glb`.
  `<unit_id>` is the unit's `id` in `data/run1/units/` (for example `art/units3d/aldric/aldric.glb`).
- The game finds the file by that path. No data change is needed: drop the file in and the stand-in goes away.
- Enemy units use their enemy id (`art/units3d/raider_grunt/raider_grunt.glb`). The 4 enemy types are
  recolors in game (tint), so one model per enemy unit is enough.

## Size and facing

| Rule | Value |
|---|---|
| Units | 1 Blender unit = 1 meter |
| Up | +Z in Blender (the exporter turns it into +Y) |
| Facing | the model looks at the viewer in Blender's **Front** view (−Y). It arrives in Godot facing +Z, the model front |
| Origin | on the ground, in the middle between the feet (the centre of its footprint) |
| One hex | 1 m from centre to corner (1.73 m across the flats) |
| Normal unit | 1.6–1.9 m tall, footprint radius at most 0.55 m |
| Big unit (ogre, siege, beast) | up to 2.6 m tall, footprint radius at most 0.8 m |
| Stars and elites | scaled in game, not in the file: 2★ ×1.12, 3★ ×1.25, elite ×1.2, boss ×1.5 |

Weapons and shields are part of the mesh, skinned to the hand bones.

## Budget

| | Normal unit | Romance option | Boss |
|---|---|---|---|
| Triangles | ≤ 10,000 | ≤ 15,000 | ≤ 25,000 |
| Materials | 1 | 1 (2 if hair needs alpha) | 2 |
| Base color texture | 1024² | 2048² | 2048² |
| Normal map | optional | optional | optional |
| Bones | ≤ 60, max 4 weights per vertex | same | same |

No light or shadow painted into the texture: the game lights the board, and the units get a soft toon
look from the game's shader. Up to about 30 units can be on the board at once, and Steam Deck is the reference.

## Rig

Humanoids use **Godot's humanoid bone names** (`SkeletonProfileHumanoid`). Then one set of animations works on
every humanoid, and the game can find the head and hands for effects and health bars.

```
Root
└ Hips
  ├ Spine ─ Chest ─ UpperChest ─┬ Neck ─ Head
  │                             ├ LeftShoulder ─ LeftUpperArm ─ LeftLowerArm ─ LeftHand
  │                             └ RightShoulder ─ RightUpperArm ─ RightLowerArm ─ RightHand
  ├ LeftUpperLeg ─ LeftLowerLeg ─ LeftFoot ─ LeftToes
  └ RightUpperLeg ─ RightLowerLeg ─ RightFoot ─ RightToes
```

- Fingers are optional (`LeftThumbMetacarpal`… as in the Godot profile). Hair, cape and skirt bones may be added
  under any bone; give them their own names.
- Rest pose: T-pose or A-pose, facing −Y in Blender.
- **Mixamo** rigs work too: rename the `mixamorig:` bones to the names above
  (`mixamorig:LeftArm` → `LeftUpperArm`, `mixamorig:LeftForeArm` → `LeftLowerArm`, `mixamorig:LeftUpLeg` →
  `LeftUpperLeg`, `mixamorig:LeftLeg` → `LeftLowerLeg`, `mixamorig:Spine1` → `Chest`, `mixamorig:Spine2` → `UpperChest`).
- Non-humanoids (beasts, siege engines) can use any bones, but need the same animation names.

## Animations

Names must match exactly (lower case). Put them in the same `.glb` as actions (the exporter writes every action).

| Name | Loop | Length at 1× | Notes |
|---|---|---|---|
| `idle` | yes | 2–4 s | breathing, weight shift |
| `walk` | yes | 1 step cycle | the game sets its speed: one hex takes 0.5 s at 1× fight speed |
| `attack` | no | 0.8 s | **the hit lands at 50%** (0.4 s). The game speeds it up or slows it to match attack speed |
| `cast` | no | 1.0 s | ability. The spell goes off at 50% |
| `hit` | no | 0.3 s | small flinch, played on top of anything |
| `die` | no | 1.2 s | ends lying down; the game holds the last frame, then fades it |
| `victory` | yes | 2–4 s | plays on the winners when a fight ends |
| `stunned` | yes | 1–2 s | optional; the game uses `idle` + stars if it is missing |

Ranged units use `attack` for the shot; the game spawns the arrow or bolt at the right hand at 50%.

## How the game loads it

`UnitModel` (`scripts/presentation/unit_model.gd`) does this for every unit on the board:

1. If `art/units3d/<id>/<id>.glb` exists, it loads it, finds its `AnimationPlayer` and plays the animations above.
   Missing animations fall back to simple motion on the whole model (bob, lunge, tilt).
2. If not, it builds a stand-in: a body, head and a role prop (shield for Knights and Royal Guard, bow for
   Archers, staff for Mages and Clerics, blade for others), colored by the unit's color, with the same
   animation names done in code.
3. On top it adds the star pips, the cost-colored base ring, the partner ♥ and the elite "!".

Godot imports `.glb` files by itself (no plugin). Keep the default import settings; the checker in step 7
reads the file the same way the game does.
