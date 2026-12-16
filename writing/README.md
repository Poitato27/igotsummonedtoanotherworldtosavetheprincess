# Writing

All the game's words, as data. GDD v1.5 is the source of truth for the rules; [WORLD.md](WORLD.md) is the world and
style bible every writer follows.

| File | What it is | Rows |
|---|---|---|
| [roster.csv](roster.csv) | All 28 units: name, title, age (all 21+), cost, origin, classes, Heart 3 trait, run 1 or unlock, pitch, personality, art tags (`look`), bio, voice id | 28 |
| [chats.csv](chats.csv) | Bond chats. Normal units: step1 + step2 (about 40 words). Romance options: heart1-5 (about 60 words) with the SFW scene setup and the `[ADULT SCENE: ...]` placeholder. #6-#8 have both. 2 replies each, both fine | 86 |
| [quiet_word.csv](quiet_word.csv) | A Quiet Word: each partner's 5 worries, one per Night Effect that never nerfs her traits, with 2 replies | 40 |
| [events.csv](events.csv) | The 6 day events (card text max 120 characters) | 6 |
| [old_friends.csv](old_friends.csv) | An Old Friend: each partner's friend and card text | 8 |
| [night_effects.csv](night_effects.csv) | Night Effect names, dawn-card mood line, buff and nerf text | 8 |
| [midnight_bonuses.csv](midnight_bonuses.csv) | Midnight Bonus cards with who gave it | 10 |
| [relics.csv](relics.csv) | Relic cards (the 10 named in the GDD) | 10 |
| [enemies.csv](enemies.csv) | Enemy types and the 3 bosses | 7 |
| [hang_out_pool.csv](hang_out_pool.csv) | Normal-unit Hang Out lines, 2 per class | 10 |
| [glossary.csv](glossary.csv) | Player-facing glossary (every "Shown = yes" term, traits, enemy types) | 54 |
| [tips.csv](tips.csv) | One-line first-time tips | 20 |
| [new_this_run.csv](new_this_run.csv) | "New this run" card lines for runs 2-5 | 5 |
| [story.csv](story.csv) | First-run intro, run won and run lost text | 9 |

**Voiced lines** (partner short lines and the enemy leader) are in `tools/voice/lines.csv`, because the voice batch
script bakes them from there (see `docs/pipelines/voice.md`): 28 per romance option + 11 for Lord Malgrave = 235.

## Placeholders the game fills in

- `{partner}` your partner's first name, `{friend}` her old friend's name (old_friends.csv), `{trait}` her Heart 3
  trait, `{reply_a}` / `{reply_b}` the replies of tonight's worry (quiet_word.csv).
- `[On the wall at dawn.]` at the start of a chat is a stage note: show it in italics, not as speech.
- `[ADULT SCENE: <name>, heart <N>, <context>]` marks the content-pack scene. Explicit text is written outside this
  repo and ships only in the content pack. `scene_sfw` is what the base game's scene and CG show.

## Rules

- Every character is an adult (age column, all 21+). No incest or step-family, no non-consent, no captives, no
  mind control, no monsters, no real people. Romance is mutual, sober and enthusiastic. Full list in WORLD.md.
- Very simple English. One currency: gold. Voiced lines max 12 words.
- Run the checker after every edit:

```
python tools/writing/check.py
```

It checks counts and coverage, word and character limits, ages, the run-1 trait rule, and banned words
(the GDD's string-table lint plus content words). Word counts that drift more than 20% are warnings.

## In Godot

Each CSV has a `.import` file set to **Keep File**, so Godot ships it as-is instead of reading it as a
translation table. Load it with `FileAccess.get_csv_line()`; the first row is the header. Ids match the GDD's
data names (unit ids in roster.csv, Night Effect ids, voice ids), so the code thread can build `UnitData`,
`RomanceData`, `BondRewardData` and `LineSetData` resources from these files with a small import script.
