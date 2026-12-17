# What Flagship's review method did, and what we learned

Flagship is Jorn's earlier game (Godot 4.7 .NET space game, about 1,400 commits). It had a review method that
worked well. This page says what it was, with the commits that show it, so nothing gets lost.
The method for this game is in [README.md](README.md). It keeps every lesson below.

## What Flagship did

1. **Expert panel on the build, with numbered items.** A panel of specialists played or looked at a build and
   wrote a fix list. Every item had a short id by area: `H1`-`H17` (HUD), `FL1` (flight), `M2` (map), `S8` (sound),
   `A1`-`A8` (art, readability), `E1` (editor), `V1`-`V24` and `V4-S1` (look rounds), `P01`-`P07` and
   "panel b39 item 13" (the panel on build 39). Each fix commit names the ids it fixes.
   Examples: `8fecf04` "HUD panel fixes (expert panel H1-H6)", `419b659` "Build 37 fix list H1, H5, ...",
   `9e2dbcf` "(panel b39 item 13)", `c10ae03` "Round 4 art fixes ... (V4-S1)".
2. **Code review rounds.** A separate thread read the code and sent its fixes as one PR per round:
   round 3 had 48 fixes, round 4 had 65, round 5 had 43 (`cd99e5d`, `10aa2b8`, `2b8a7eb`). Single finds were also
   fixed by number ("code review #18", `bbd8cb7`).
3. **Self-review of each area, by really using it.** When an area was done, the builder used it end to end and fixed
   what broke: "Map editor self-review (a Scorch Wall style map from Empty, every piece, save, reload, 28 undos and
   redos: all round-trip)" (`02f086b`), "HUD self-review fixes" (`af25688`), "Flight review fixes" (`f421653`),
   "Fleet AI review fixes" (`d5c0799`), "Training and progression review fixes" (`853d27b`).
4. **Truth pass.** Every text the player reads must say the real number from the game values, not an old one:
   "Truth pass, cards and loadout: ... true texts for Tail gun (600 m) ..." (`7097799`, `b371f4e`, `25a87e7`).
5. **Catalog gate before every build.** A new thing is only done when it has a name, a one-line text and a picture in
   the catalog. `CatalogCheck` runs before every export and exits 1 if something is missing (README, "Catalog rule").
6. **Shot rigs: the real game at real sizes.** Scenes that put the game in an exact state and save frames:
   LaneShots, StructShots (`--dists=3000,800`, fixed camera distances), HavenShots, `--vp=3840x2160` for a true 4K
   frame, Steam Deck 1280x800. "HUD page: sweep at 4K, 1080p and Steam Deck with before and after" (`f4f6167`).
   Many test switches jump straight to a moment (`--slot=raid@40`, `--hq-break=N`, `--tour-step=N`).
7. **Review pages.** Models "as they are in the game" on one web page per group (art-pipeline.md, "Review pages"),
   and pick pages with codes (`E1`, `E2` enemy fighter candidates, `2c7cb93`) so Jorn picks by code.
8. **Look changes stay off until Jorn picks.** "Lighting and post pass, off by default until Jorn picks
   (--look=new to see it)" (`12f05e2`).
9. **Jorn's words are the bug report.** Fixes quote him and go back to the build he liked: "Your guns look as in
   build 38 again (Jorn: a flashing orb instead of the lasers)" (`85115b9`).
10. **Measure before and after, and mark guesses.** Fix commits give numbers: "frame mean 69.2 (build 38 67.7,
    before 73.2)" (`90690e3`). Any number not measured on the current build is marked **(unchecked)**
    (docs/performance-guidelines.md).
11. **Real-time checks for timing bugs.** "Real-time checks: Training 1, Veil Reach and Scorch Wall 10 min each,
    0 overlapping lines" (`74f4c8f`). Every shipped map's Check is clean (`56e20ce`).
12. **Playtest page and feedback sheet.** One page per build with a checklist in tabs per area (General, Flight,
    Waves, Combat, ..., Performance) (`64a622c`), and one feedback sheet in play order, also for friends new to the
    game.
13. **Play log.** A local JSONL log per session: screens, deaths, stuck for 90 s, frame rate under 45, quits and
    crashes. No network, no names. Never on a test run (`7b4a279`). Jorn's playtests came back with facts, not only
    memory.
14. **Docs show the current state only.** "Performance docs show the current state only: ... fix list removed (all
    done)" (`79a7e54`).
15. **Owner review of risky code.** "Slot runner hardening (owner review of 30ceb0a)" (`66527ef`).

## Lessons

- **Look at the real game, at the real size.** Panels and Jorn judged frames from the game, never mocks.
- **Every note gets an id and every fix names it.** That made 40-65 fixes per round trackable.
- **A fresh reader finds what the builder can't.** Code review rounds by another thread found 40-65 real bugs each.
- **Use the thing like a player, end to end,** with save, load, undo and the pad. That is where data loss hid.
- **Text must say the truth.** A tooltip with an old number is a bug.
- **Gates beat good intentions.** The catalog check stopped bad builds because it exits 1.
- **Jorn picks looks.** New looks wait behind a switch or on a pick page.
- **Numbers or "(unchecked)".** No claim without a measurement.

## What did not work so well in Flagship

- **Ids clashed.** `H1` meant one thing in the expert panel and another in the build 37 fix list. `P01`, `V1`,
  `V4-S1`, `item 13` all used different schemes.
- **Fix lists lived in chats and pages**, not in the repo, so no check could see them and nobody could tell
  which items were still open.
- **No "checked" step.** An item was done when the fix was pushed, not when a new shot showed it fixed.
- **The panel often came after Jorn played** (build 38 review, panel b39). Jorn found look problems first.
  In this game the same thing happened on 16 Dec: Jorn saw the 3D models before any look review and stopped
  the work.
- **Review rounds were ad hoc,** started when someone thought of it.

The method in [README.md](README.md) fixes each of these.
