# Sound and music: proposed GDD text

For GDD v1.8. The GDD had no sound section yet; this adds §9b and two small edits. Built in the repo:
`docs/pipelines/audio.md`.

## New §9b Sound and music (after §9)

> ## 9b. Sound and music
>
> - **One job per sound.** Every sound tells you something: you bought, you sold, a unit combined, a
>   fight started, a hit landed, a unit fell, you won or lost. No sound plays for something that didn't happen.
> - **Six buses, one per slider:** Master, Music, Sound effects (SFX), UI, Ambience, Voice. Master has a
>   limiter so many hits at once never clip. Music and Ambience dip a little when a voice line plays.
> - **Music:** five loops: start menu, day (castle), night prep, fight, big fight / boss. Tracks cross-fade
>   (about 1 s). Short music stings for: the night starts (a horn), fight won, fight lost, night won,
>   night lost. The music dips under a sting. Instrumental only, medieval: lute, flute, drums, low strings,
>   horns, choir for bosses.
> - **Ambience:** a night loop (wind, crickets, torches) under the whole night and a day loop (birds,
>   courtyard) for the day and menus.
> - **Shop and board sounds:** buy, sell, reroll, lock, unlock, Level Up, pick up, place, 2-star and 3-star
>   combine (a bigger sound for 3 stars), gold at a won fight, and a soft buzz when a press is refused.
> - **Fight sounds:** fight start; swing (melee), arrow (archers), magic shot (mages, clerics); hit, and a
>   heavy hit at 150+ damage; ability cast, heal, shield; enemy falls, your unit falls.
> - **Never noise:** each sound has a cap on copies at once and a shortest gap between starts (for example
>   sword hits: 4 at once, 45 ms apart), and fight sounds get a small random pitch (±4%). A 20-unit fight
>   stays readable.
> - **Loudness:** voice −18 LUFS, music −20, stings −19, ambience −27; sound effects peak −3 dB, then
>   set by ear per sound. Steam Deck speakers are the reference.
> - **The fight sim never plays sound.** A watcher on the night screen reads the fight's event list and
>   plays the sounds. Sound can never change a fight or a replay.
> - **Where sounds come from:** stand-ins are made from code in the repo (`tools/audio/`, our own work).
>   The real music is made on the dev PC with ACE-Step 1.5 in ComfyUI (prompts in
>   `tools/audio/prompts.toml`); better effects may come from Stable Audio Open (free under 1M USD yearly
>   revenue) or CC0 packs. Every sound file has its source and licence in `audio/audio_manifest.json` and
>   in `CREDITS.md`. Never use a model or pack whose licence says "non-commercial".
> - **Swapping a sound never needs code:** the game reads ids from `audio/audio_manifest.json`;
>   `tools/audio/add.py` puts a new file in place with the right loudness.

## §10 Settings and accessibility: Audio line

Replace:

> **Audio:** master, music, sound effects, UI, ambience and **voice** sliders (0–100). Mute when the window is not focused. Subtitles for voiced lines are always on.

with:

> **Audio:** master, music, sound effects, UI, ambience and **voice** sliders (0–100; defaults 80 / 70 /
> 80 / 80 / 70 / 90). Moving the sound effects slider plays a hit so you hear the level. Mute when the
> window is not focused. Subtitles for voiced lines are always on.

## §8 Tech: folder line

Replace the `audio/` line with:

> `audio/           # sfx/*.wav, music/*.ogg, ambience/*.ogg + audio_manifest.json (sound ids, bus, volume, source, licence); vo/<speaker>/<key>.ogg + vo_manifest.json`

## §12 Decisions log: new row

> | D81 | *(v1.8)* Sound: six buses = six sliders; five music loops (menu, day, night prep, fight, boss) + five stings; night and day ambience; every shop, board and fight action has a sound, capped per sound; the sim never plays sound; stand-ins made from code, real music from local ACE-Step 1.5; source and licence logged per file. | §9b, §10 | Test: buses match the sliders, every sound id the code plays has a file, the sim and rules have no audio. `tools/dev/sound_trace.gd` lists the sounds of the tutorial night |
