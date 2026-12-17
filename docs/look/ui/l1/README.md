# L1: every screen in Heraldry (GDD v1.9 §11)

31 screens at 1280x800, built from HTML. Only the traits and numbers of GDD v1.9.

- `contact_sheet.jpg`: all screens on one page. `contact_sheet_grey.jpg` and `contact_sheet_deutan.jpg`
  are the grey-scale and red-green color-blind (deutan, Machado 2009) copies.
- `shots/<name>.jpg`, `shots/<name>_grey.jpg`, `shots/<name>_deutan.jpg`: one per screen.

## Rebuild (cloud is fine, no GPU)

```
pip install rembg onnxruntime opencv-python-headless pillow numpy
python3 make_plates.py    # clean field plates (old hexes, units, HUD removed) -> ../a/plate_*.jpg
python3 make_sprites.py   # unit cut-outs, card art, raider, talk art -> ../a/
python3 build.py          # writes the 31 *.html pages
node shot.js              # Playwright -> out/*.png (out/ is not committed)
python3 post.py           # shots/*.jpg + grey + deutan + contact sheets
```

Code: `base.css` (tokens and shapes), `hud.py` (field, tray, banners, glyphs, unit data), `build.py` (pages).
Arms and badges come from `../../heraldry/sprite.svg.txt` (made by `heraldry/make_heraldry.py`).

## Screens and the GDD L1 list

| L1 item | Files |
|---|---|
| Prep, clean run-1 version with tip 1 | `01_prep_run1_tip`, `01b_prep_run1` |
| Prep stress version (run 6, level 8, full bench + extra slot, Bounty, side panel open) | `02_prep_stress` |
| Prep with a unit in hand (+1 shows on the trait banners) | `03_prep_carry` |
| Heraldry card template | shop cards on every prep page, side panel on `02` |
| Fight, fight result with bond gain, "why you lost" line | `04_fight`, `05_result_win`, `06_result_loss` |
| Boss intro | `12_boss_intro` |
| Relic pick + "Run saved" | `13_relic_pick`, `14_night_end` |
| Midnight Bonus | `09_midnight_bonus` |
| Sealed letter | `15_letters_tray`, `16_letter_open` |
| Talk scene, after a reply | `17_talk`, `18_talk_after_reply` |
| Heart CG frame, content pack off | `19_heart_cg`, `20_heart_pack_off`, `21_heart_reached` |
| Units tab | `23_units_tab` |
| Roll of Arms | `24_roll_of_arms` |
| Loss run end | `25_run_end_loss` (and win: `26_run_end_win`) |
| Also | `07_new_this_run`, `08_night_start`, `10_perk_pick`, `11_event`, `22_hub_castle`, `27_partner_pick`, `28_gallery`, `29_title`, `30_pause_settings` |

## Layout rules used (GDD §9a prep table)

Top band y 0-70, help line 70-96, trait column x 0-180, side panel x 1000-1280. Board 7 columns in x 200-1000,
wall y 540-650 with the gate at x 560-720, bench 9 slots of 84 px (extra slot at x 128-212), shop tray
y 660-800: purse, level block with odds, 5 cards, pennants, Start Fight seal. Run 1 hides Level Up, the timer
and the odds. Units scale 0.8 on the top row up to 1.0 at the front.

## Tried and dropped

Shop cards as hanging banners and as arch-top cards. Banner tails ate 16 px of card height, arch tops ate the
art. Plain cut-corner cards won.

## Stand-ins (to replace)

- Unit sprites and card art are cut from the concept sheet (`staging/look/sheets/chars.jpg`) with rembg.
  Normal units without art show their trait charge and "art in L4".
- Field plates are the round-3 renders with the old marks painted out; small smudges remain. L2 paints the
  real field and wall. The gate is drawn in SVG.
- The hub uses the old `../a/hub.jpg`, which still has soft boxes from the old HUD baked in.
- Talk and heart art is Isolde's partner-pick portrait, upscaled.
- Isolde's ability text says "(from data)": the GDD does not set ability text.

## Still to do

- Fresh-eyes check (GDD §11): a person who never played an autobattler names everything on each screen in
  10 seconds. This needs a real person. Not done yet.
