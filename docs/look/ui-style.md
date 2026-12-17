# UI style: Heraldry

Picked 17 Dec 2026 over two other directions (Ink ledger, Night signal) after real-size mocks of the prep screen.
Full study (what top games do per screen, the "default AI UI" tells, why Heraldry): the Claude Doc
"UI study: how to look like nothing else". Mocks and their source: `docs/look/ui/`.

**The idea:** the UI is made from the castle's own banners, shields, pennants and wax seals, in flat heraldic
colors. Each color means one thing. Each heroine has a house color and her own coat of arms.

## Type (OFL, Google Fonts)

| Role | Font | Size at 1280x800 | Rule |
|---|---|---|---|
| Big titles, heroine names | Grenze Gotisch 800 | 28 px or more | Never body text or numbers |
| Body, buttons, labels | Alegreya Sans 500/700 | 20 px or more | Sentence case |
| Small tags | Alegreya Sans SC 700 | 14 px or more | Short tags only (CASTLE, KNIGHT) |
| Numbers | Alegreya Sans 800 | 22 px, key numbers 44-52 px | Biggest thing in its block |

No Cinzel.

## Colors (tincture rule: never a color on a color, never a metal on a metal)

| Name | Hex | Means |
|---|---|---|
| Sable | `#17141B` | Base dark, trays, text on linen |
| Linen (metal) | `#EFE7D4` | Panels, cards, text on colors |
| Gold (metal) | `#E3B53C` | Money and controller focus only |
| Red | `#B5262F` | Enemy, damage, danger, Start Fight |
| Blue | `#2C5AA8` | Your side, XP, mana |
| Green | `#2D7A4C` | Heal, tier 2 |
| Purple | `#6D3F8A` | Tier 4 |
| Rose | `#C9577A` | Bonds and hearts only |

Shop tiers (card field color): 1 grey `#8A8F99`, 2 green, 3 blue, 4 purple, 5 gold.
Heroine house colors: `staging/style_guide.md`.

## Panels

- Five shapes: banner (hangs from a rod, swallow-tail or point), pennant (buttons, replies), shield (one big
  number), linen sheet (text), wax seal (the one main action per screen, bottom right).
- Square or cut corners. No rounded boxes, no see-through dark glass, no glow.
- Hard sable shadow, 3-6 px offset. One fine cloth noise on linen. Max 2 patterns per screen.

## Icons

- Heraldic charges: one flat shape, one color, readable at 24 px. Trait steps = more charges or more quarters.
- One set only. No emoji, no mixed packs. Never let an image model paint text or symbols.

## Motion and sound (every UI move has a sound)

| Event | Motion | Time |
|---|---|---|
| Focus moves | Lift 10 px, stitched gold outline snaps on | 80-120 ms |
| Panel opens | Banner drops and swings once | 220 ms, ease-out, small overshoot |
| Confirm | Seal stamps 110% -> 100%, thump | 120 ms |
| Buy | Card flies to bench, coin clink | 250 ms |
| Number change | Count up, tick per step | 300-600 ms |
| Castle hit | Shield shakes, red flash | 300 ms; screen shake only for big hits and bosses |

Routine moves under 150 ms. Nothing loops except a slow sway on the focused banner.

## Controller

- One focus style everywhere (stitched gold outline + lift), visible on every background.
- Bumpers switch tabs and heroines. A confirm, B back, X reroll, Y level up.
- A dialog takes focus and holds it. Hold A for anything that cannot be undone.

## Re-render the mocks

`cd docs/look/ui && node shot.js heraldry ledger signal heraldry_talk` (needs Playwright and internet for the
fonts). Writes 1280x800 PNGs next to the HTML files.

## Mocks (all Heraldry unless named)

| Screen | File |
|---|---|
| Prep (and the two other directions) | `ui/heraldry.jpg`, `ui/ledger.jpg`, `ui/signal.jpg`, before: `ui/now_default.jpg` |
| Dawn talk scene | `ui/heraldry_talk.jpg` |
| Day hub with a building open | `ui/hub.jpg` |
| Partner pick | `ui/partner.jpg` |
| Gallery page | `ui/gallery.jpg` |
| Run end | `ui/runend.jpg` |
| Title | `ui/title.jpg` |

Hub, partner, gallery, run end and title come from `ui/pages/*.html` + `ui/her.css` + `ui/icons.svg.txt`:
`python3 gen.py && node shot.js hub partner gallery runend title`. Other heroines on the rail use normal-unit
portraits as stand-ins; scene thumbnails are placeholders.

## House arms and trait badges

Vector shapes in `heraldry/svg/` (made by `heraldry/make_heraldry.py`, review sheet `heraldry/sheet.jpg`).

- 8 coats of arms, one per romance option (`arms_<unit id>.svg`). Where it can, the charge puns on her name
  (old "canting arms"): a rook for Greta Rook, a wren for Wren Halloway, a kestrel for Kestrel Dunmore, marsh
  water for Elodie Marsh.
- Trait badges (`trait_<trait>_<1-3>.svg`): the tier is the number of charges. **Classes** have a colored shield
  with a white charge; **origins** (Royal Guard, Elven, Order of the Flame) have a white shield with a colored
  charge. Plain charges for small use: `charge_<trait>.svg`.
- Every shape is checked at 24 px and in grey-scale on the sheet.
