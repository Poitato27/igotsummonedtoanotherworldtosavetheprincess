# Voice lines

> **Fresh start (18 Dec 2026):** this method and the 9 designed voices (`tools/voice/voices.json` + `ref/`) are
> kept. The old written lines are not: `lines.csv` and `bark_keys.toml` are empty until the new writing is done.
> Parts below that name the old game (the line list, "In the game", `writing/`, GDD sections) describe the
> archived game on branch `archive/main-2026-12-18`; use them as an example of how to wire voice into the new one.

Every partner short line and the enemy leader's lines are voiced, locally, with **Qwen3-TTS 1.7B** (Apache 2.0, so
the audio can ship in a commercial game). This is Flagship's proven method (`tools/audio/vo` there: 3 speakers,
hundreds of lines), adapted to companions with moods instead of a radio filter.

## Why this tool

Checked in Dec 2026 against the other local options:

| Model | Licence | Voice from a description | Emotion | Verdict |
|---|---|---|---|---|
| **Qwen3-TTS 1.7B** (VoiceDesign + Base) | Apache 2.0 | yes: design a voice from words, then clone it | through the description (tones below) | **use**: installed and proven in Flagship; no real voice needed |
| Chatterbox (Resemble AI) | MIT | no, needs a reference clip | exaggeration slider | backup for more emotional range; needs a clip to clone (use a Qwen-designed clip, never a real person's) |
| Kokoro 82M | Apache 2.0 | no, fixed stock voices | none | too flat for companions; fine for placeholder UI lines |
| F5-TTS, XTTS-v2, Fish Speech | non-commercial weights | | | **not allowed** in a sold game |

Rules: never clone a real person's voice (no actor's clip, no celebrity); every voice is designed from a written
description (`voices.json`). If a human voice actor is hired later, `lines.csv` is already the recording script
(with tone and context per line) and the game reads the same files.

## How a voice stays the same (method A, the standard for every voice)

Picked by Jorn on 17 Dec 2026 after an Isolde test: the old way (one calm reference clip, lines cloned from it)
gave **flat, monotone, boring** lines. The Base clone model has no "instruct": it copies the *melody* of its
reference clip. So a flat clip gives flat lines, and a lively clip gives lively lines. Method A makes the
reference lively and keeps the woman the same.

1. `voices.json` describes each speaker twice:
   - `instruct` + `ref_text`: her normal, calm voice. This is only the **anchor** (her real pitch and timbre).
   - `lively.instruct` + `lively.ref_text`: the same woman, "expressive and lively like a skilled audiobook
     actress, melody that clearly rises and falls, a smile in the voice, never flat or robotic". The
     `lively.ref_text` must have a shout or exclamation, a question, a small laugh ("Hah.") and a warm aside, in
     character and safe for work. Example (Isolde): *"Hold the gate, all of you! Again? Really? Hah. Fine. We have
     weathered worse nights than this one, and when the sun comes up, I will bake the bread myself."*
2. `bake.py` designs the anchor once (`ref/<SPEAKER>_anchor.wav`), then designs **4 lively candidates** and keeps
   the one that (a) still sounds like the same woman (speaker similarity to the anchor >= 0.95) and (b) stays
   close to her normal pitch (median pitch within 5 semitones of the anchor), with (c) the most pitch movement
   (range + spread, measured with librosa pyin). It saves `ref/<SPEAKER>.wav` + `.txt` and the numbers in
   `ref/<SPEAKER>_design.json`. Isolde's test: candidate 1 won (similarity 0.99, +4.6 semitones); candidate 4 was
   +9 semitones and sounded like another woman, which is why the pitch gate exists.
   **Commit `ref/`: it locks the voice.** Listen before baking more; delete her `ref/<SPEAKER>*.wav` and run again
   until it is right.
3. Every line is cloned from that lively clip (Base model) with livelier sampling (temperature 0.95, top_p 0.9).
   Each line gets **4 takes** (`--takes`). Whisper checks the words; takes with wrong words or a pitch more than 4
   semitones off her voice are dropped; the take with the most pitch movement is kept.
4. Tones (warm, teasing, worried, ...) are **off by default**: the lively clip plus the line's own punctuation
   already carries the mood. `--tones` turns the old per-tone references back on if a line really needs one.
5. Post-pass: trim to 40 ms of silence, cap pauses at 0.35 s, normalise to **-18 LUFS** per line with a true-peak
   ceiling of **-1 dBTP** (ASWG-R001's target for handheld/portable play; the Deck is the reference device), mono
   Ogg Vorbis. The mix level is set by the Voice bus, not by the files.
6. A **mouth track** goes into `game/audio/vo/vo_manifest.json` for the portrait's mouth (see "Lip sync" below).

Do not go back to a calm reference for cloning, and do not raise her pitch to sound "lively": both were tried
and rejected (flat, or a different woman).

## Writing and baking

```
python tools\voice\scaffold.py                       # adds a row for every bark key still missing (bark_keys.toml)
(write text and tone in tools\voice\lines.csv: any spreadsheet, keep UTF-8 CSV)
VPY tools\voice\bake.py --only KNIGHT_COMMANDER --limit 3   # first: design her voice, bake 3 lines, listen
VPY tools\voice\bake.py                               # everything changed since the last bake
VPY tools\voice\check.py                              # lengths, pauses, loudness, stale files, missing keys
VPY tools\voice\transcribe.py                         # Whisper listens back: skipped words, mangled names
VPY tools\voice\check.py --speaker                    # every file sounds like its own speaker
```

`lines.csv` columns: `speaker, key, text, tone, say, context`. `say` is an optional respelling for the model
when a name is misread (the subtitle still shows `text`). A line with empty `text` is not baked; the game
shows nothing for it. Re-bake happens per line when its text, `say` or tone changes; removed lines' files are
deleted.

**Writing for TTS:** 2 subtitle lines at most (a bark auto-dismisses; `check.py` flags lines over 6 s). Short
sentences. Spell numbers as words. Punctuation is direction: a comma is a small pause, an ellipsis a long one,
an exclamation mark raises energy. Names the model mispronounces go in `say` ("Ser Aldric" -> "Sir All-drick").

The line list is `bark_keys.toml`, from GDD v1.5 §7: per romance option 28 lines in 3 sets by heart level
(a = hearts 0-1, b = 2-3, c = 4-5): dawn 9, end of night 6, Hang Out 6, plus "we lost a fight" 1, run end 2,
A Quiet Word 2 and An Old Friend 2 (openers). The enemy leader (Lord Malgrave) speaks before each of the 3 bosses
and once after each romance option's Heart 3. Every voiced line is max 12 words. Chats, Quiet Word worries and
scenes are text and live in `writing/` (old game, archived).
`check.py --unwritten` fails until every key has text: the GDD's "every line in all 3 sets" check, for audio.
`python tools/writing/check.py` checks the word limits of every line.

## Content pack lines

Lines for the explicit content pack are written by Jorn and never stored in this repo:

```
VPY tools\voice\bake.py --lines D:\private\lines_private.csv --out <content pack>\audio\vo
```

Same voices (`ref/`), same post-pass, own manifest in the pack. In the SFW script those moments appear only as
`[ADULT SCENE: <who>, <context>]`.

## In the new game

The `Audio` autoload plays baked lines, and heart scenes are voiced beat by beat. How to add the heart scene
lines: [`audio.md`](audio.md), "Voices".

## In the game (old game, archived: an example to copy)

- `VoLibrary` (`scripts/presentation/vo_library.gd`) reads the manifest: `stream(id)`, `text(id)`, `mouth_track(id)`,
  `bark_seconds(id, multiplier)`. Ids are `<speaker lowercase>/<key>`, e.g. `knight_commander/heart_1`.
- `PortraitAnimator.speak(vo, id)` plays the line on an `AudioStreamPlayer` (bus **Voice**) and flips between
  the neutral and `mouth_open` frames along the mouth track. It returns false when a line is not baked yet,
  so the bark falls back to text only.
- Bark timing: a bark stays `max(3 s x display multiplier, line length + 0.5 s)` (GDD §7, §10).
- Settings: a **Voice** volume slider joins master, music, SFX, UI and ambience (GDD §10); "Bark frequency" also
  limits voiced barks. Subtitles are always shown with voice.
- Create the audio buses once in the Godot editor (Audio tab): Master > Music, SFX, UI, Ambience, Voice.

## Lip sync (from the Isolde puppet test, 17 Dec 2026)

- Mouth shapes come from the sound, not the loudness: **Rhubarb Lip Sync 1.14** (MIT, command line) reads the
  line's audio plus its text (`-d line.txt --extendedShapes GHX -f json`) and gives shapes A-H and X with times.
- 7 small mouths per heroine: closed, parted, slight, half, open, soft "o", "oo". Map: X/A closed, B and H
  slight, C half, D open, E soft "o", F "oo", G parted.
- Keep every mouth **small, matte, thin simple lines**. A big open mouth looks scary (Jorn, twice). When making
  mouths with klein edits, add "same flat anime line art style, small thin mouth drawn with simple lines, matte
  lips, no lipstick, no gloss", and paste back only the mouth area (whole klein frames shift the face).
- Swap mouths with no crossfade (a crossfade shows two sets of lips). Test project: `/mnt/project-files/puppet_test/`.
