# Sound and music

How the game's sound works, how the stand-in sounds are made, and how to make better ones on the dev PC.
Proposed GDD text: [../audio/gdd-changes.md](../audio/gdd-changes.md).

## What is in the game now

| Kind | Ids | Bus | File |
|---|---|---|---|
| UI clicks | `ui_move` `ui_confirm` `ui_back` `ui_toggle` `ui_error` `ui_open` | UI | `audio/sfx/*.wav` |
| Shop and bench | `buy` `sell` `reroll` `lock` `unlock` `level_up` `gold` `combine_2` `combine_3` `pick_up` `place` | SFX | `audio/sfx/*.wav` |
| Fight | `fight_start` `swing` `hit_sword` `hit_heavy` `arrow_shot` `magic_shot` `cast` `heal` `shield` `death_enemy` `death_ally` | SFX | `audio/sfx/*.wav` |
| Stingers (short music) | `win` `lose` `night_card` `night_won` `night_lost` | Music | `audio/music/*.ogg` |
| Music loops | `menu` `day` `night_prep` `fight` `boss` | Music | `audio/music/*.ogg` |
| Ambience loops | `amb_night` `amb_day` | Ambience | `audio/ambience/*.ogg` |

`audio/audio_manifest.json` lists every id with its file, bus, volume (`db`), how many may play at once
(`max`), the shortest gap between two starts (`gap_ms`), length, and **where it came from** (`source`,
`licence`). The game reads only this file, so a sound can be swapped without touching code.

**All of these are made from code** by `tools/audio/` (numpy + ffmpeg, no AI, no samples). We own them
outright, so there is nothing to license. They are simple and clean, good enough to playtest with, but
they are stand-ins: the real music should come from the ACE-Step pipeline below.

## How the game plays sound

- **Buses** (`default_bus_layout.tres`): Master, Music, SFX, UI, Ambience, Voice, the same six as the
  Settings sliders (`Settings.BUSES`). Master has a limiter (-0.5 dB) so many hits at once never clip.
  Music and Ambience have a compressor keyed by the Voice bus, so they dip a little when a partner talks.
- **AudioManager** (autoload, `scripts/audio/audio_manager.gd`): a pool of 24 players for one-shots, two
  music players for cross-fades, one ambience player. Fight sounds get a random pitch of +-4% so repeats
  don't sound the same. A stinger dips the music by 14 dB while it plays.
- **Game code** calls the static helper `Audio`: `Audio.play("buy")`, `Audio.music("fight")`,
  `Audio.ambience("amb_night")`. It does nothing if the AudioManager is missing, so tools that run with
  `godot -s` still work.
- **SoundLimiter**: per sound, at most `max` copies at once and `gap_ms` between starts. A big fight
  with 20 units stays readable and never gets loud.
- **The fight sim never plays sound.** `NightSounds` (`scenes/night/night_sounds.gd`) watches the night and
  the fight's event list and plays the matching sounds. A test fails if `scripts/combat/`, `scripts/night/`
  or `scripts/core/` mention audio.
- **Where each sound is hooked:**
  - Start menu: `menu` music + `amb_day`. Menus: `ui_move` (cursor), `ui_confirm`, `ui_back`, `ui_toggle` (value change).
  - Settings: moving the Sound effects slider plays a hit so you hear the level.
  - Night card: `night_card` horn, `night_prep` music, `amb_night` the whole night.
  - Prep: buy, sell, reroll, lock/unlock, Level Up, pick up / place, combine (2 and 3 stars), `ui_error` on a refused press.
  - Fight: `fight` music (`boss` music in the night's big fight), `fight_start`, then per event: attack
    (`swing`, `arrow_shot` for archers, `magic_shot` for mages/clerics), hit (`hit_heavy` at 150+ damage),
    `cast`, `heal`, `shield`, deaths.
  - Result: `win` or `lose`, `gold` on a win. Midnight Bonus: `level_up`. Night end: `night_won` / `night_lost`.
  - Day screen: `day` music + `amb_day`; `buy` on a buy, `sell` on undo, `ui_error` on a refused buy,
    `ui_move` / `ui_open` for the cursor and tabs, `ui_confirm` on an event answer.
- **Check the hooks without listening:** `godot --headless --fixed-fps 60 --path . -s tools/dev/sound_trace.gd`
  plays the tutorial night by script and prints every sound that starts.

## Loudness rules

| Kind | Target | Why |
|---|---|---|
| Voice lines | -18 LUFS (voice.md) | the loudest thing; always heard |
| Music loops | -20 LUFS | sits under voice |
| Stingers | -19 LUFS | short, a bit above the music they dip |
| Ambience | -27 LUFS | felt more than heard |
| Sound effects | peak -3 dBFS, then `db` per sound in the manifest | LUFS means little under 0.4 s; set by ear |

Default sliders: Master 80, Music 70, SFX 80, UI 80, Ambience 70, Voice 90 (`settings.gd`). Steam Deck
speakers are the reference: check there before locking levels.

## Remake the stand-ins

```
pip install numpy          # any Python 3.11+; ffmpeg on PATH (winget install Gyan.FFmpeg)
python tools/audio/bake.py              # everything, about 30 s
python tools/audio/bake.py fight boss   # only these
python tools/audio/bake.py --list       # ids, buses, sources
```

Sounds are recipes in `tools/audio/sfx.py` (one function per id) and `tools/audio/music.py` (one `Track`
per loop: tempo, key, mode, chords, instruments, drum pattern). Change a recipe, re-bake that id, then open
the Godot editor once so it imports the new file. Same recipe = same file.

**New sound:** add a function to `sfx.py` and an entry in `SOUNDS`, run `bake.py <id>`, call
`Audio.play("<id>")` where it should play, and add the id to `NightSounds.USES` if NightSounds plays it.

## Make better music on the dev PC (ACE-Step 1.5 in ComfyUI)

[ACE-Step 1.5](https://github.com/ACE-Step/ACE-Step-1.5) makes full music tracks from a text prompt
(10 s to 10 min), runs locally, and is supported natively in ComfyUI (templates "ACE-Step 1.5 Music
Generation AIO" and "... Workflow"). It needs under 4 GB VRAM for the small setup; the RTX 4080 (16 GB)
runs the 2B turbo model with the 1.7B planner comfortably.

**Licence:** the ACE-Step 1.5 code is MIT, and its page puts no limit on commercial use of what it makes.
Check the licence on the model card when you download the weights and write it in `--licence` below.
**Do not use** MusicGen / AudioCraft weights (CC-BY-NC: no commercial use) or any model whose card says
"non-commercial".

1. Update ComfyUI (`E:\AI\ComfyUI`, needs a build from 2026 with ACE-Step 1.5 nodes).
2. Download `ace_step_1.5_turbo_aio.safetensors` into `E:\AI\ComfyUI\models\checkpoints\` (the all-in-one
   file; links on the [ComfyUI ACE-Step 1.5 page](https://docs.comfy.org/tutorials/audio/ace-step/ace-step-v1-5)).
3. Start ComfyUI, open Templates > Audio > "ACE-Step 1.5 Music Generation AIO".
4. Use the prompts in `tools/audio/prompts.toml` (one per track, with tempo and key that match the
   stand-ins). Set the length to a whole number of bars: `bars x 4 x 60 / bpm` seconds (the file lists it).
   Make 4-8 takes per track, keep the best.
5. Put the pick in the game:
   ```
   python tools/audio/add.py fight E:\AI\out\princess\audio\fight_03.flac --loop-seconds 27.83 ^
       --source "ACE-Step 1.5 turbo AIO, prompts.toml [fight], seed 1234" --licence "ACE-Step 1.5 (MIT code; weights: see model card)"
   ```
   `--loop-seconds` cuts it to the loop length and cross-fades the seam. `add.py` sets the loudness and
   writes the manifest; `bake.py` will never overwrite it. `add.py fight --reset` goes back.
6. Add a line to the Sound table in `CREDITS.md`.

## Better sound effects (optional)

- **Stable Audio Open** (Stability AI, runs in ComfyUI, good at short effects: hits, whooshes, coins,
  ambience). Licence: Stability AI Community License: free for commercial use while yearly revenue is
  under 1 million USD; read the current terms at stability.ai/license before shipping. Use with `add.py`.
- **Recorded or bought packs:** only CC0, or a licence that allows commercial use in an adult game with no
  attribution problem. Log every file with `add.py --source "<pack name, author, link>" --licence "<licence>"`
  and in `CREDITS.md`.
- Keep effects short (under 1 s for fight sounds), mono, and with no silence at the start (`add.py` trims it).
