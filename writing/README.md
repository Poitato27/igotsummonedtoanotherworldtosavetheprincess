# Writing

All the game's words, as data. GDD v1.9 is the source of truth for the rules; [WORLD.md](WORLD.md) is the world and
style bible every writer follows.

| File | What it is | Rows |
|---|---|---|
| [roster.csv](roster.csv) | All 28 written units: name, title, age (all 21+), cost, origin, classes, Heart 3 trait, pitch, personality, art tags (`look`), bio, voice id. 1.0 plays 20 of them (GDD §4); the 8 cut units stay here, switched off | 28 |
| [chats.csv](chats.csv) | Bond chats. Normal units: step1 + step2, the sealed letters (about 40 words). Romance options: heart1-5 (about 60 words) with the SFW scene line; hearts 3-5 also the `[ADULT SCENE: ...]` placeholder. #6-#8 have both. 2 replies each, both fine | 86 |
| [scenes.csv](scenes.csv) | Heart scenes: Hearts 1-2 about 250 words (SFW only: a talk, a first kiss); Hearts 3-5 about 450 words with the SFW setup, `[Fade to black.]`, the `[ADULT SCENE: ...]` placeholder (same as chats.csv `scene_adult`) and a short morning after. Heart 4 holds `{worry_passage}` (heart4_worry.csv), Heart 5 holds `{recall}` (heart_lines.csv) | 40 |
| [welcome.csv](welcome.csv) | Run 1, day 2 dawn: your partner's welcome chat (about 60 words, 2 replies, no bond) | 8 |
| [partner_lines.csv](partner_lines.csv) | Text-only partner short lines: per set (a = hearts 0-1, b = 2-3, c = 4-5) 2 end-of-night and 6 Hang Out lines, plus 1 `fight_lost` line | 200 |
| [asks.csv](asks.csv) | Her ask, one per night from run 3: the 5 shared templates filled from her data + her signature ask. `text` shows as "♥ Isolde asks: ...", `done` is her line when it is done, `short` names it in her Heart 4 chat, `check` says how the fight log checks a signature ask | 48 |
| [advice.csv](advice.csv) | Her advice after a lost fight: one line per check in GDD §7 order (`order` 1-9; the enemy type tip has 4 lines, one per enemy type) | 96 |
| [quiet_word.csv](quiet_word.csv) | A Quiet Word: each partner's 5 worries, each tied to a different starter trait (by the Night Effect that buffs it), with 2 replies. `main` = her first worry in data | 40 |
| [heart4_worry.csv](heart4_worry.csv) | Her Heart 4 scene's worry passage (about 60 words), one per worry: the worry comes to a head and she chooses to stay | 40 |
| [heart_lines.csv](heart_lines.csv) | Heart 4 chat sentence in 2 versions (`h4_ask` names the ask you did most with her, `h4_general` if none) and the 2 Heart 5 recall sentences (one per Heart 2 reply) | 32 |
| [events.csv](events.csv) | The 5 day events (card text max 120 characters). The `an_old_friend` row is cut (see below) | 6 |
| [old_friends.csv](old_friends.csv) | Cut with An Old Friend (see below) | 8 |
| [night_effects.csv](night_effects.csv) | Night Effect names, dawn-card mood line and buff ("+1 trait", no nerfs) | 8 |
| [midnight_bonuses.csv](midnight_bonuses.csv) | Midnight Bonus cards with who gave it | 10 |
| [relics.csv](relics.csv) | Relic cards | 10 |
| [enemies.csv](enemies.csv) | Enemy types and the 3 bosses | 7 |
| [hang_out_pool.csv](hang_out_pool.csv) | Normal-unit Hang Out lines, 2 per class | 10 |
| [glossary.csv](glossary.csv) | Player-facing glossary (every "Shown = yes" term, traits, enemy types) | 54 |
| [tips.csv](tips.csv) | One-line first-time tips | 20 |
| [new_this_run.csv](new_this_run.csv) | "New this run" card lines | 5 |
| [story.csv](story.csv) | First-run intro, run won and run lost text | 9 |

**Voiced lines** (partner short lines and the enemy leader) are in `tools/voice/lines.csv`, because the voice batch
script bakes them from there (see `docs/pipelines/voice.md`). `writing/voiced_lines.csv` is a copy the game reads
(a test checks they match: copy it again after editing). Per romance option **24 voiced lines** (GDD v1.9 §7):
dawn 9 (`dawn_a/b/c_1-3`), reacting dawn 4 (`dawn_breached`, `dawn_ask_done`, `dawn_heavy_loss`, `dawn_clean`,
checked in that order), run end 6 (`run_won_strong/damaged/breached`, `run_lost_early` for nights 1-2,
`run_lost_n3`, `run_lost_n4`) and heart reached 5 (`heart_1-5`). Lord Malgrave: 3 boss lines in 1.0
(`boss_ram`, `boss_hunter`, `boss_final`); his 8 `heart3_*` taunts are after launch. 8 × 24 + 11 = 203 rows.
Scripts only: the voices are made later on Jorn's PC.

**Cut in GDD v1.9, kept as data until game step G1:** the An Old Friend event (`events.csv` row `an_old_friend`,
`old_friends.csv`, the old-friends table in WORLD.md) and the 8 cut units (roster.csv `availability` = `unlock`;
their step chats stay in chats.csv). The game code still reads them, so they are removed together with the code
in G1. G1 also moves Magda Stone to the Order of the Flame in roster.csv and data (GDD §4), and sets the Travelling
Merchant to 6 gold in data (the card already says 6).

## Placeholders the game fills in

- `{worry_passage}` in a Heart 4 scene: her passage for the worry you heard most with her (none or a tie: her
  `main` worry). `{recall}` in a Heart 5 scene: `h5_recall_a` or `_b`, by your reply in her Heart 2 chat.
- `{partner}` your partner's first name, `{reply_a}` / `{reply_b}` the replies of tonight's worry (quiet_word.csv).
- `{trait}` and `{unit}` in advice.csv: the trait or unit the advice check found.
- `{ask}` in heart_lines.csv `h4_ask`: the `short` text of the ask you completed most with her (ties: the lower
  template number; the signature ask is template 6). The Heart 4 sentence shows as her first sentence, right after
  the stage note of her heart4 chat.
- `[On the wall at dawn.]` at the start of a chat is a stage note: show it in italics, not as speech.
- `[ADULT SCENE: <name>, heart <N>, <context>]` marks the content-pack scene. Explicit text is written outside this
  repo and ships only in the content pack. `scene_sfw` is what the base game's scene and CG show.

## Rules

- Every character is an adult (age column, all 21+). No incest or step-family, no non-consent, no captives, no
  mind control, no monsters, no real people. Romance is mutual, sober and enthusiastic. Full list in WORLD.md.
- Very simple English. One currency: gold. Partner short lines (voiced and text) max 12 words.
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
