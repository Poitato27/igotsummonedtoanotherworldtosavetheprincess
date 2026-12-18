# I Got Summoned to Another World to Save the Princess

**Fresh start, 18 Dec 2026.** Jorn wiped the slate: new look, new objects, new game build, new UI, new writing.
Only two things carry over, because they work:

| Kept | Where | Why |
|---|---|---|
| How we make voice lines | [`tools/voice/`](tools/voice), how-to in [`docs/voice.md`](docs/voice.md) | Method A (lively reference clip, lines cloned from it, Qwen3-TTS). The 9 designed voices (`voices.json` + `ref/`) are kept too. |
| The balanced unit numbers | [`reference/balance/`](reference/balance) | Health, attack, armor, speed, mana, traits and abilities that the sims tuned. A plain reference to build the new game on. |

The written voice lines were **not** kept (`tools/voice/lines.csv` is empty): they did not sound like normal
English. New lines come from a proper writing process (stories first, then lines).

## Where the old project is

Nothing was deleted. Everything from before the fresh start is on GitHub:

- `archive/main-2026-12-18`: the whole old game (Godot code, art, UI, writing, GDD copy, tools, docs).
- `archive/<old branch name>-2026-12-18`: every other old branch (for example `archive/visual-concept-look-2026-12-18`).
- The old history is also still in `main`'s git history, before the "Fresh start" commit.

Old project files (GDD versions, builds, concept art, tests) are in the project folder `archive_2026-12-18/`.
