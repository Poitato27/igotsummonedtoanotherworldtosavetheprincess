# Game text

Text that the game picks at run time. Plain JSON, so Godot loads it with
`JSON.parse_string(FileAccess.get_file_as_string(path))` and it doesn't get imported as a translation.
Every word follows [`docs/WRITING_STYLE.md`](../../../docs/WRITING_STYLE.md).
`python tools/writing/check_text.py` checks both files (CI runs it).

## `advisor_tips.json`: the advisor's tip on the day screen

At the start of a run you pick one of the 8 heroines as your advisor (GDD section 4). Every day she gives one
tip about tonight in the speech bubble next to her on the wall (GDD section 6).

- `tips.<heroine id>.<key>` is a list of texts. Heroine ids match the unit ids (`isolde`, `maren`, `greta`,
  `elodie`, `sera`, `wren`, `kes`, `astrid`). Every heroine has every key.
- `keys` lists every key in order, with its `group` and when it matches (`when`).

**How the game picks today's tip:**

1. Go through the `must` keys in the order they're listed. The first one that matches is today's tip.
2. If no `must` key matches, collect every `pool` key that matches today and pick one with the run's random
   numbers. Don't pick the key she used yesterday unless it's the only one that matches.
3. A key can have more than one text. A text with `needs` only counts when that buy is in **Ready to buy**
   today (the building is built, at the right level, and the buy isn't resting). Pick one of the usable texts
   at random. Every key has at least one text without `needs`, so there's always one to use.
4. On a normal night the enemy type key always matches, so step 2 never comes up empty.

The tip is picked once at dawn and stays the same for that day, even if you buy things.

## `short_evenings.json`: Hang Out with nothing ready

When you Hang Out with a unit and she has no heart ready, and you don't pick a favorite moment, the game plays
a short evening (GDD section 8): text on a dark screen, no art, no voice, then the +6 bond.

- One shared, generic pool of 24 for every unit, heroine or not. Heroines are made individual by their heart
  scenes, not here.
- `{name}` is the unit's short name. The texts never use he or she, so they work for every unit.
- Each entry in `lines` is one click.
- Pick at random, but not one this unit has seen in its last 3 Hang Outs.

## `advisors.json`: the Start a run screen

- `intro` is the line at the top of the advisor pick: what an advisor is and why you'd pick one.
- `heroines.<id>` is the "why pick her" line shown next to her picture when she's selected.

## Story files

All story beats have the same shape: `{"who": "", "line": "..."}`, one click each. `who` is `""` for
narration, `"you"` for the player, or a heroine id when she speaks in that beat (show her portrait). `line` is
the full text, quotes included. A beat can also have `"face"`: `smile`, `laugh`, `shy`, `sad`, `angry` or
`surprised`, the face her talk plate shows on that beat. Without it the game picks the face from a few plain
words in the line ("laughs", "blushes", "smiles", "tears"...) and otherwise shows her plain face
(`src/ui/talk_plate.gd`).

| File | Shape | When it plays |
|---|---|---|
| `hearts.json` | `hearts.<heroine>.<heart number>` = list of beats; `titles.<heroine>.<n>` = scene name; `favorite_moments.<heroine>.<n>` = list of `{title, from, to}` (beat indexes, inclusive, counting only the beats the base game plays) | Hang Out with a heart ready. A heart with no entry isn't written yet. |
| `arrival.json` | `beats` = list of beats. A `\n` in a line is a pause on the same screen. | Once, before night 0 of the first run. |
| `run_end_lines.json` | `lines.<heroine>.won` / `.lost` | The advisor's line on the run end screen. |
| `boss_lines.json` | `bosses.brannoc` and `.vex`: `intro`, `half`. `bosses.malgrave`: `intro`, `half`, `final_stand`, `defeat`, `victory` | `intro` on the boss prep screen, `half` at half health, `final_stand` on the Final stand prep, `defeat` when you beat him, `victory` when the castle falls. |
| `dawn_lines.json` | `lines.<heroine>.breached` / `.heavy_loss` / `.clean` / `.plain`, each a list | One a day from a heroine on your board. Use the first key that matches last night: breached (castle health 37% or less), heavy_loss (the castle lost 10 or more health), clean (no fight lost), else plain. |
| `unit_chats.json` | `chats.<unit id>.1` / `.2`, one line each (about 40 words) | On the fight result where one of the 12 other units reaches bond step 1 or 2 (they have no Hang Out). |
| `why_voices.json` | `voices.<heroine>.win` / `.loss`, one short tail each | The why line on a fight result, said by the first heroine on your board, with her tail after it. |

**Adult beats.** Hearts 3, 4 and 5 each have one beat shaped `{"adult": "[ADULT SCENE: Name, context]"}`, placed
after the scene's setup (where she asks and you say yes) and before the morning after. It's a placeholder that
Jorn fills in for the adult content pack. The base game leaves it out, so the scene goes from the setup line
that fades out straight to the morning after. Favorite moment indexes skip adult beats, and a favorite moment is
never part of one. Hearts 1 and 2 are safe for work and have no adult beat. The story behind each heroine's five
hearts is in [`docs/HEROINE_STORIES.md`](../../../docs/HEROINE_STORIES.md).

## `tips.json`: first-time tips and the tutorial's lines

The tips that show once on the real screen (GDD section 7): the thing a tip is about is lit, the rest dims,
and one sentence explains it. Every tip the player has seen is listed on the title's Tips page.

- `tips.<id>.text` is the one sentence (one sentence only, at most 140 characters). `tips.<id>.name` is its
  short name on the Tips page. The ids are fixed by the game: the night's lessons (`shop`, `bench`, `traits`,
  `combine`, `reroll`, `lock`, `elite` ...), the day (`day_buys`, `day_start`, `hang_out`), the build tutorial
  (`build_*`), and one `buy_<id>` for every building buy.
- `tutorial.*` are the tutorial's other lines: the offer on the first New run, the banner ("{fight}" and
  "{fights}" are filled in), the tutorial run's end screen and the build tutorial's buttons.

## `barks.json`: fight barks

A short line in a bubble over a heroine on your board (GDD section 8). Every heroine has both moments.

- `first_cast`: she casts her spell for the first time in a fight. This only happens in about one fight in
  three (picked from the run's seed, the night and the fight), so the same lines don't come every fight.
- `elite_win`: the team wins the elite fight (fight 5 of a normal night). One heroine still standing says it.
- `heart_reached`: after a won fight where she reaches a new heart (and she's still standing), she asks to see
  you later. This isn't a bark, so it can follow one, and it takes the place of the elite win line.
- Never more than one bark per fight. Pick a random line. Keep each line under 70 characters so the bubble
  stays small.
- Voice keys are `bark_<moment>_<n>`, counted from 1 in list order (`tools/voice/voice_rows.py` adds them to
  `lines.csv`).
