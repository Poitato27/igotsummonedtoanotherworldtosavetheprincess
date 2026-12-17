# How we review work

One page for every kind of review in this game: what runs, when, and what must pass.
It keeps every lesson from Flagship ([flagship-lessons.md](flagship-lessons.md)) and fixes what went wrong there.
Reviews never change game rules on their own. A rule or number change goes through the GDD first.

## The ladder

| # | Review | When | Who | Must pass |
|---|---|---|---|---|
| 1 | Auto checks | every push and PR | CI (`tests.yml`) | all green |
| 2 | Self-check | every PR | the builder | the PR checklist (`.github/pull_request_template.md`) |
| 3 | Area self-review | when an area is done | the builder | used end to end, finds in the fix list |
| 4 | Code review round | after every milestone, or every 5 merged PRs | a fresh reader (not the builder) | finds in the fix list, fixed in one PR |
| 5 | Build panel | before ANY build goes to Jorn, and once per milestone | a panel of 5 | no open "must" item |
| 6 | Jorn's playtest | when the build panel is clean | Jorn | his notes become fix list items |
| 7 | Design panel (round table) | when the GDD changes a lot | the GDD panel | every score 8 or more |

PRs still merge on their own (Jorn's rule). Reviews 3, 4 and 5 run after the merge, in rounds, like in Flagship.
Only review 5 blocks something: a build does not go to Jorn while a "must" item is open.

## 1. Auto checks (already in CI)

`tests/run_tests.sh` and the `tests` workflow, on Linux and Windows:

- GUT tests, and a fail if fewer tests ran than `tests/EXPECTED_TESTS`.
- The locked fight hash (same fight on Windows and Linux).
- GDD number check (`tests/unit/test_gdd_numbers.gd`): every marked GDD table matches the data.
- Word check: no banned words in player text (`tests/unit/test_data_checks.gd`).
- Sim speed gate and a 200-run smoke sim. The 2,000-run sim runs every night (`nightly-sim.yml`).
- Fix list check (`python3 tools/review/fixlist.py`): ids, areas and statuses in [fixlist.md](fixlist.md) are valid.

## 2. Self-check on every PR

The PR template asks for this. In short:

- **Say it in Jorn's words.** What changed for the player, in one or two lines.
- **Screens changed? Show them.** Run `tools/review/shots.sh` at `deck,1080` (add `4k` for art and text size) and
  look at the page `tools/review/sheet.py` makes, before and after. Link or attach it.
- **Truth.** Every number the player reads comes from the game data, not typed by hand. If a text and a value
  disagree, that is a bug.
- **No guesses as facts.** A number not measured on this build gets **(unchecked)** after it.
- **Fix list ids.** If the PR fixes items, name them in the title or body (`Fixes R1-DAY-1, R1-WORDS-2`) and set
  them to `fixed` with the PR number.
- **Look changes wait for Jorn.** A new look goes behind a setting or a test switch, or on a pick page with codes
  (A, B, C), until Jorn picks. Never ship the first try of a look (Jorn's rule: the game must stand out).

## 3. Area self-review

When an area is done (for example the day hub, the shop, talk scenes, Settings), the builder uses it like a
player, start to end:

- with the controller only, then the mouse only;
- save, quit, load, and check nothing changed;
- every undo and back button;
- at Deck size and at 4K;
- the odd paths: no gold, full bench, last night, a lost fight, skip everything.

Write the finds in the fix list as one round, fix them, and say "area self-review" in the PR title.

## 4. Code review round

After every milestone, or after 5 merged PRs, start a fresh reader on the diff since the last round
(`git diff <last round tag>..main`). Brief: [briefs/code-review.md](briefs/code-review.md).
The reader writes finds as `CODE` items (or the area they hit) in the fix list, then one PR fixes them:
"Code review round N (X fixes)". Tag the merge commit `review-round-N` so the next round knows where to start.

## 5. Build panel (before Jorn plays)

This is the gate Flagship was missing. Jorn should never be the first to see a look problem.

1. `GODOT=... tools/review/shots.sh <name>`: every shot script in `tools/dev/*screens.gd` at Deck, 1080p and 4K.
   Takes about a minute per size in the cloud (4K is slower).
2. `python3 tools/review/sheet.py review_out/shots/<name> --before review_out/shots/<last build>`: one page,
   sizes side by side, before and after.
3. Five reviewers, each with one view (brief: [briefs/build-panel.md](briefs/build-panel.md)):
   a player new to autobattlers, a TFT veteran, a UI and readability expert, an art director, and a romance and
   writing reader. They read the page and the GDD, and play the scripted runs if they can.
4. Each find goes in the fix list with **must** or **nice** in its Done when. Must = Jorn would notice it in his first
   10 minutes, or it breaks the look, the rules or the words.
5. Fix every must, take new shots, set items to `checked` when the new shots show the fix. At most 3 rounds.
6. Then the build goes to Jorn, with the playtest checklist ([playtest-checklist.md](playtest-checklist.md)).

New screens need a shot. When you add a screen or a moment, add it to a shot script in `tools/dev/`.

## 6. Jorn's playtest

- He gets the build, the playtest checklist (in play order, short), and the review page of the build.
- His notes become fix list items. Quote his words in the Problem cell ("Jorn: ...").
- If he liked an older build better, go back to how that build did it first, then try again.

## 7. Design panel (round table)

The GDD round tables stay as they are (`/mnt/project-files/gdd/review*`): fixed aspects, honest scores,
8 = "build it as written", rounds until every score is 8 or more, every open question answered, a clean GDD.
New: give the panel the latest build page and sim results too, so it judges the game that exists, not only the text.

## The fix list

[fixlist.md](fixlist.md) is the one list of review items for the whole game. CI checks it.

- **Id:** `R<round>-<AREA>-<n>`, for example `R1-HUD-3`. Round numbers count up for the whole game, so ids never
  clash (they did in Flagship). Areas: FIGHT, PREP, HUD, DAY, TALK, META, MENU, TUT, ART, ANIM, SOUND, VOICE, WORDS,
  RULES, CODE, PERF, SAVE, INPUT, DOCS.
- **Done when:** what a new shot or test must show. Start it with **must** or **nice**.
- **Status:** `open` → `fixed` (pushed, with the PR or commit) → `checked` (new shots or a test show it fixed).
  `wontfix` needs who decided and why. Only Jorn can wontfix a must.
- Keep the list short: when a round is all `checked`, move its rows to the end under "Done rounds".

```
python3 tools/review/fixlist.py          # check the list
python3 tools/review/fixlist.py --open   # what is left, by area
```

## Tools

| Tool | What it does |
|---|---|
| `tools/review/shots.sh <name> [sizes] [scripts]` | runs the shot scripts in `tools/dev/` at deck, 1080 and 4k into `review_out/shots/<name>/` |
| `tools/review/sheet.py <shots> [--before <shots>]` | one HTML page of all shots, sizes side by side, before and after |
| `tools/review/fixlist.py [--open]` | checks the fix list, prints what is open |

`review_out/` is not in git. Post a review page as an artifact or attach it to the thread.

## Still to build (in order)

1. **Play log** (Flagship lesson 13): today every finished night already leaves a file in `user://playtests/`
   (`night_screen.gd`). Grow it to a log per session (screens, fights lost, quits, crashes, slow frames), never
   sent anywhere and never on a test run, so Jorn's playtests come back with facts. Do it with the build threads
   so it does not clash with their work.
2. **Truth check in tests:** check that numbers in tips and tooltips come from data (like the GDD number check).
3. **Shot scripts for every screen**: talk scenes with the puppet, the Gallery pages, the boss nights, the
   final boss retry.
