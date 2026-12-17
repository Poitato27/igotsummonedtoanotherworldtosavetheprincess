# Fix list

The one list of review items for the game. How it works: [README.md](README.md#the-fix-list).
CI runs `python3 tools/review/fixlist.py`. Keep one table per round, newest round first.

## Round 1: first look at main (17 Dec, main @ b6f3c69)

Shots: `tools/review/shots.sh r1` (all 45 shots at deck, 1080 and 4k). One reader (the thread that set up this
method), not yet a full build panel. Round 2 should be the first full build panel.

| ID | Area | Shot or screen | Problem | Done when | Status | Fixed in |
|---|---|---|---|---|---|---|
| R1-CODE-1 | CODE | settings_screens (all) | Shot scripts save to the real user folder: settings_screens swaps Reroll to F and keeps it, so later shots (and Jorn's own game, if run on his PC) show F for Reroll and a changed FPS cap. Night shots also write night logs into the real playtest folder. | must: shot runs never change the player's settings, saves or logs | fixed | #41: shots.sh gives every script its own user folder |
| R1-DAY-1 | DAY | day_screens/07_units_tab | The tip box at the bottom covers the last unit row (Ottilie Brand: her Hire button is hidden) at every size. | must: no row or button hidden behind a tip at deck, 1080 and 4k | fixed | #42 |
| R1-WORDS-1 | WORDS | day_screens/07_units_tab, day_screens/12_gallery | "Story coming soon" shows to the player for Wren, Kestrel and Astrid. | must: no placeholder text in a build Jorn plays (real text, or hide the line) | fixed | #42 |
| R1-WORDS-2 | WORDS | screens/07_fight_start, screens/08_fight_mid, screens/06_prep_board | Prep and fight say "Lose = −4 castle health". GDD §4 (Board) says prep shows "If you lose: up to −X". | must: the text matches the GDD | fixed | #42 |
| R1-WORDS-4 | WORDS | screens/06_prep_board, day_screens/07_units_tab | Prices show as "Xg" ("Reroll · 2g", "Level Up · 8g", "Hire 5g", "1g unit"). GDD §4 (Controls) says: no "Xg" text anywhere, every price uses the coin glyph. | must: every price uses the coin glyph | fixed | #42 |
| R1-WORDS-3 | WORDS | day_screens/10_night_2_prep | Shop cards show a "BACK" tag with no explanation on the card. | nice: the tag says what it means (for example "Back row") or the unit card explains it | fixed | #42 |
| R1-MENU-1 | MENU | settings_screens/16-20, meta_screens/2_unlocks_page | Settings, Controls, Tips and Roll of Arms sit on a flat grey screen, not the painted look. Check in the game first: it may only happen in the shot script. | must: every menu page has a painted or dimmed game backdrop | fixed | #42 |
| R1-FIGHT-1 | FIGHT | screens/07_fight_start, screens/08_fight_mid (1080) | The front row of hex lines is drawn over the stone wall at the bottom of the field. | nice: no board lines on top of the wall at any size | fixed | #42 |
| R1-DOCS-1 | DOCS | README.md | The README still says the start menu opens on a 3D board with 3D unit models; the game is the painted 2D field now. | must: README "Play it" and "Layout" match the build | fixed | #42 |
