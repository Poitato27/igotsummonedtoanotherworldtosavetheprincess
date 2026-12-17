# Build panel brief (read fully)

You are one of 5 reviewers looking at a build of **I Got Summoned to Another World to Save the Princess**: an adult
medieval castle-defence autobattler (Godot 4, painted 2D field, Heraldry UI, controller first, Steam Deck size).
The build goes to Jorn (the solo dev) only when this panel has no open "must" item.

## What you get
- The review page: `review_out/shots/<name>/index.html` (every screen at Deck 1280x800, 1080p and 4K, with the
  last build next to it). The moderator gives you the path or the artifact link.
- The GDD: `docs/gdd/GDD.md` (rules and words the game should show).
- The look rules: GDD §9a "Look and UI" (the Heraldry style guide is `docs/look/ui-style.md` on branch `visual/concept-look`).
- The fix list so far: `docs/review/fixlist.md`. Do not repeat an item that is already there.

## Your view (one each)
1. **New player**: never played an autobattler. Can you tell what to do on every screen? What confuses you?
2. **TFT veteran**: is the shop, board, bench, traits and fight read as fast as in TFT? What is missing or slow?
3. **UI and readability**: text size at Deck (nothing under about 16 px at 1280x800), contrast, overlap, focus
   marker, button prompts, the same thing looking the same everywhere.
4. **Art director**: does it look like one game? Painted field, units, portraits, Heraldry panels, light, colour
   meaning. Does it stand out from other autobattlers, or look like a template? (Jorn's rule: never the first answer.)
5. **Romance and writing**: her lines, chats, Gallery, tone, simple English, adults only, no placeholder text.

## Rules
- Judge the real shots, at the real size. Zoom to 100% on Deck shots before you judge text.
- Every find is one row for the fix list: `| ID | Area | Shot or screen | Problem | Done when | Status | Fixed in |`.
  Use the round number the moderator gives you and areas from `docs/review/README.md`. Status `open`, Fixed in empty.
- **Done when** starts with **must** or **nice**. Must = Jorn would notice it in his first 10 minutes, or it breaks
  the look, a rule, or the words. Be strict: at most 8 musts per reviewer.
- Say what you saw, where (shot name), and what done looks like. No vague "polish the UI".
- Do not change game rules. If a rule seems wrong, write a RULES item; the GDD decides.
- No open questions: if you are unsure, pick an answer and say why.
- Very simple English.

## Output
Write only your rows (a Markdown table with the header above) to the file the moderator names, then a 3-line
summary: your top must, how the build reads overall, and one thing it does better than other autobattlers.
