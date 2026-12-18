# Talk puppet (heroine chats and scenes)

Decided by Jorn, 17 Dec 2026: **every heroine uses the Godot layered puppet. No Live2D** (it needs hand rigging
in Cubism Editor, which we can't do). If a puppet looks stiff, fix it inside the puppet.

## How one heroine is made (Isolde was the test)

1. **Locked-pose portrait**: WAI-Illustrious + her LoRA, knee-up, facing the player, arms clear of the body.
   One pose for all heroines.
2. **Layer split**: See-through (ComfyUI node) splits it into about 19-23 layers and paints in the hidden parts
   (face under the eyes, so blinks look clean). About 6 min and 15 GB VRAM the first run on the 4080.
3. **Puppet files**: `prep_layers.py` turns the layers into full-size PNGs + `puppet.json` (parts and pivots:
   neck, hips, hair root).
4. **Mouths**: 7 small drawn mouths (closed, parted, slight, half, open, soft "o", "oo") made with FLUX.2 klein
   edits. Paste back **only the mouth area** with a soft oval (whole klein frames shift the face). Prompt must say
   "same flat anime line art style, small thin mouth drawn with simple lines, matte lips, no lipstick, no gloss".
   No big open mouth: it looks scary. `add_mouths.py` cuts them into the puppet.
5. **In Godot** (`HeroinePuppet`): breathing, head tilt, hair sway shader, blink by squash, mouth swaps with no
   crossfade.
6. **Lip sync**: Rhubarb Lip Sync reads each voice line + its text and gives mouth shapes over time
   (see [voice.md](voice.md#lip-sync-from-the-isolde-puppet-test-17-dec-2026)). Voices use method A (voice.md).

Weak spots seen on Isolde, to fix in the puppet: each arm is one layer, armour is one layer. Split those parts by
hand in Krita or with a second See-through pass when a pose needs them to move.

Tools: `tools/puppet/` (`prep_layers.py`, `add_mouths.py`, and the test `heroine_puppet.gd` + `hair_sway.gdshader`).
The game copy is `scripts/presentation/heroine_puppet.gd` (class `HeroinePuppet`) with `art/shaders/hair_sway.gdshader`.
In the game a heroine's layers go in `art/puppets/<unit id>/` (the PNGs + `puppet.json`); the talk scene and the run
end use the puppet when that folder exists, else her painting. Isolde's test layers are in. The throwaway test
project and clips are in the shared project files `puppet_test/`.
