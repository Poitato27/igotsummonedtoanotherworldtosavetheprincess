# Sound in the game

This page explains how music, ambience, stings, sound effects and voices work in the game (GDD section 9,
"Sound and voice"), and how to swap a placeholder for a real sound.

## How it works

The `Audio` autoload (`game/src/audio/audio_director.gd`) plays every sound. Each sound has an id in
`game/data/audio/sounds.json`, along with its kind, its loudness (`db`) and a short note on what the real sound
should be (`want`).

For each id, the game uses the first file it finds:

1. The real sound: `game/audio/<folder>/<id>.ogg` (or `.wav`). The folder is `music`, `ambience`, `stings` or
   `sfx`.
2. The placeholder: `game/audio/placeholder/<id>.ogg`.

So to put in a real sound, you save it under the right name and folder, and that's all. No code changes. The
placeholders are simple synth sounds. They only show that the right sound plays at the right moment.

To make the placeholders again (for example after adding an id to `sounds.json`):

```
python tools/audio/make_placeholders.py
```

It needs numpy and ffmpeg. The test `tests/unit/test_audio.gd` fails if any id has no file.

## When each sound plays

| Moment | What plays |
|---|---|
| Title screen | Night theme (calm) and night ambience |
| Start a run, day on the wall, castle grounds, boon pick, run end | Day theme and dawn ambience |
| Night, fight prep | Night theme (calm layer) and night ambience |
| A fight runs | The tense layer (drums) fades in over the calm one |
| Boss card (fight 5 on nights 5 and 10) | Boss sting, then the boss theme until the boss fight ends |
| Fight won / lost | Win or loss sting. A boom on the wall when the castle takes damage |
| A heart scene opens | Heart sting |
| Buy, sell, reroll, lock in the shop | Coins, cards, latch |
| Three copies join into a stronger unit | Star-up shimmer |
| Hits, shots, spells, heals, a unit falls | Short effects, thinned out so a busy fight doesn't turn into noise |
| A castle buy with gold | A handful of coins |
| A building is built or levelled up | Hammer knocks |
| Any button | A soft click |

Stings push the music down for a moment, and so do voiced lines.

The two night layers (`music_night_calm` and `music_night_tense`) play together. **They must be the same length
and tempo**, or they drift apart. The test checks their lengths.

## Volume settings

Settings has rows for All sound, Music (music, ambience and stings), Effects, and Voices. The Voices row shows up
only once a voice line is baked. The buses are `Master`, `Music`, `SFX` and `Voice`.

## Voices

Voice lines are made with the kept method in [`voice.md`](voice.md) (Qwen3-TTS, lively reference clip). `bake.py`
now writes them into the game: `game/audio/vo/<speaker>/<key>.ogg`, listed in `game/audio/vo/vo_manifest.json`.

- **Heart scenes:** `python tools/voice/voice_rows.py` adds a row to `tools/voice/lines.csv` for every beat where a
  heroine speaks. Only the words in quotes are spoken, and the narration stays text. The key is
  `heart_<heart>_<beat>`, for example `heart_1_04`. Run it again after the heart scenes change. Then bake as
  usual. In the game, each beat plays its line if it's baked and stays silent if it isn't.
- **Fight barks:** the same tool adds a row for every line in `game/data/text/barks.json` (key
  `bark_first_cast_<n>` or `bark_elite_win_<n>`). The bubble shows the text, and the voice plays when it's baked.
- Heroine id to voice speaker: isolde KNIGHT_COMMANDER, maren COURT_MAGE, greta MERC_CAPTAIN, elodie
  ROYAL_PHYSICIAN, sera FLAME_SPELLBLADE, wren GATE_WARDEN, kes WILDFIRE_SCOUT, astrid WINTER_DUCHESS, Malgrave
  ENEMY_LEADER (`AudioDirector.SPEAKERS`).

## Where real sounds can come from

All of these allow use in a game you sell:

- **Music:** ACE-Step 1.5 runs locally in ComfyUI, its licence is MIT, and its model card says the music can be
  used commercially. Make the two night layers as one track first, then split them (drums vs the rest), so they
  stay in step.
- **Sound effects:** Kenney's audio packs are CC0 (free for any use, no credit needed), for example "RPG Audio"
  (foley, footsteps, weapons) and "Interface Sounds".
- Note where each sound came from in `CREDITS.md`.
