# Writing style: the whole game

One way of writing for everything the player reads or hears: story scenes,
voice lines, menus, buttons, tips, tooltips and the tutorial.

The model is the three sample stories Jorn approved on 18 Dec 2026
(Isolde's bread, Greta's money book, Maren's candle):
https://claude.ai/artifact/6GWvHzrWAQV1jzgLMy4cxw

## The three rules

1. **Easy words.** No word above B2 level (CEFR). If a word is C1 or C2, swap
   it for a common one. "lopsided" becomes "crooked", "muffled" becomes
   "through her fingers", "bookkeeping" becomes "contract".
2. **Normal English that flows.** Write like a person talks. Use contractions
   (I'm, don't, it's, you'll). Join ideas into full sentences. Never three
   tiny sentences in a row.
3. **Pace it for the screen.** A real pause or a key moment gets its own line
   (one line = one click). Everything else flows together in one line.

Easy words do NOT mean short, choppy sentences. That was the old mistake
(about 4 words per sentence, almost no contractions). It made everyone
sound like a robot.

## Story and voice lines

- Write the scene first. Short lines (dawn lines, barks, night-end lines)
  are cut from scenes later and point back to them.
- Every scene has a place, what she wants right now, what's in the way,
  a turn, and how things are different at the end.
- People don't say their feelings out loud. They joke, dodge, or do
  something (she keeps the ugly loaf; she moves the candle to where she
  can see it).
- Each heroine sounds like herself. Swap her name for another heroine's: if
  nothing feels wrong, rewrite.
- "my lord" only when it means something (formal, cold, or teasing). At
  most once or twice a scene.
- Narration is "you", present tense, and flows: "She looks up, sees it's you,
  and promptly goes back to her work as if you were expected."
- Ban list: "I noticed.", counting things for effect, smells as scene
  openers, "slow and unhurried", a neat moral at the end, every line ending
  on a punchline.
- Content: every character is an adult (18+, stated). No explicit sex
  writing: use `[ADULT SCENE: who, context]`. Consent is clear on the page.
  No incest, no non-consent, no other flagged themes.

## UI text (menus, buttons, tips, tooltips, tutorial)

Same easy words and the same friendly voice. The player should feel the
same game in a tooltip as in a story.

- **Buttons:** one to three words, a verb first. "Start night", "Buy",
  "Sell unit", "Back". Not "Proceed", "Confirm purchase", "Initiate".
- **Tips and tutorial:** full, normal sentences that talk to the player.
  "Drag a unit onto the board to put it in the fight." Not
  "Drag unit. Place on board. Unit fights."
- **Tooltips:** say what it does, then the number. "Heals the unit with the
  lowest health for 40." Lead with the effect, not the name.
- **Errors and warnings:** say what happened and what to do. "You need 3
  more gold." Not "Insufficient funds."
- **Game terms:** use the same word every time (gold, unit, trait, heart,
  night, day). Never two names for one thing. Keep a short term list in the
  GDD and stick to it.
- **No fake old talk in the UI either.** "Thee", "hath", "Let us begin" are
  out. Medieval look, modern words.
- **Numbers:** digits in the UI ("3 gold"), words are fine in story
  ("three kids").


### Key words: one meaning each

Never use one word for two things. These are fixed:

| Word | Means only | Not |
| --- | --- | --- |
| bench | the slots under the board | "the wall" |
| castle health | your life in a run | "the walls" |
| the wall | the place you stand at dawn (day screen) | the bench, castle health |
| Walls | the building | |
| team | your side | "army" (that's the enemy) |
| skill | a unit's special move | "ability", "spell" (story may still say spell) |
| Danger 1 to 5 | the harder difficulties | "level" |
| castle level, building level | how big the castle or a building is | |
| heart | a mark on a heroine's bond bar | "step" (steps are for traits) |
| ready / wait | a night buy that can't be bought yet | "rest" |
| seconds | time, always written out | "s" |
| Castle grounds, New run | the screen names | "To the castle", "Start a run" |

### Before and after

| Before | After |
| --- | --- |
| Insufficient gold. | You need 3 more gold. |
| Proceed to night phase? | Start the night? |
| Unit acquired. | Isolde joins your army. |
| Synergy activated: Knight (2). | Knights: 2 on the board. They take less damage. |
| Bond level increased. | Isolde likes you a bit more. (Heart 2) |

## Check before it goes in the game

1. Every word is B2 or below. When in doubt, swap it.
2. Read it out loud. If you wouldn't say it to a friend, rewrite it.
3. No runs of tiny sentences; contractions are used.
4. Pauses and key moments have their own line, the rest flows.
5. Same game terms as the GDD term list.
6. Content rules are met.
