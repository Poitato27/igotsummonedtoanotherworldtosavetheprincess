# Code review round brief (read fully)

You are a fresh reader. You did not write this code. Review the changes since the last round:

    git diff review-round-<N-1>..main        # or the first commit, for round 1
    git log --oneline review-round-<N-1>..main

The game: Godot 4.8, GDScript with static typing, data in `.tres` Resources, a deterministic fight sim
(`scripts/combat/`, seeded RNG, fixed tick, no floats) kept apart from the screens. Tests: `tests/run_tests.sh`.

## Look for (in this order)
1. **Wrong behaviour**: the code does not do what the GDD (`docs/gdd/GDD.md`) or the PR says. Off-by-one, a state
   not reset between nights or runs, a save that drops a field, a value read before it is set.
2. **Lost work**: save, load, quit, retry, back and undo paths. Anything that can lose a run or a setting.
3. **Determinism**: sim code that reads time, floats, unseeded random, dictionary order, or screen state.
4. **Truth**: a player text with a typed number that should come from data.
5. **Input**: something only the mouse or only the pad can do; a button that does two jobs on one screen.
6. **Speed**: work every frame that could run once; big allocations in the fight loop.
7. **Tests**: a change with no test that would catch it breaking again.

## Rules
- Each find is one fix list row: `| R<N>-<AREA>-<n> | AREA | file:line | Problem | Done when | open | |`.
  `Done when` starts with **must** or **nice**. Area is the game area it hurts (CODE if none fits).
- Only real finds you can point at a line for. No style notes unless they hide a bug.
- Do not change game rules or numbers. A rule doubt is a RULES item.
- Then fix every must in one PR titled "Code review round N (X fixes)", set the items to `fixed` with the PR number,
  add a test where it is cheap, and tag the merge commit `review-round-N`.
