# Screen inventory

Every screen in the game, from GDD v1.7 and the current build. "Seen" is how often a player sees it in one run
(about 40 min). Art is what the screen needs from the look. Screens marked **big** are the ones the look must get
right first, because the player spends most of the run there.

## Front end

| # | Screen | What it shows | Seen | Art |
|---|---|---|---|---|
| 1 | **Title / main menu** **big** | Game title, Continue, New Run, Unlocks, Gallery, Settings, Quit. Key art behind. | every launch | 1 key art (castle + partner), logo |
| 2 | First launch | 3 questions: text size, adult content on/off (only with the pack), volume. | once | reuses title art |
| 3 | Settings | Audio, video, controls (remap), gameplay, accessibility. | rare | UI only |
| 4 | **Run setup / partner pick** **big** | The 5 (later 8) romance options side by side: portrait, traits, role words, 12-word pitch, "Next: Heart X". Then starting perk and difficulty. Run 1 marks a suggested partner. | every run | 8 full portraits, a backdrop |
| 5 | Unlocks | Unlock Points, 18 unlocks in 3 tiers (units, relics, Market, perks), price, locked or bought. | between runs | unit card art, relic and building icons |
| 6 | **Gallery** | One page per unit: bond bar, rewards, outfits, locked entries with what is needed, scene replay, best difficulty per partner. | between runs | portraits, outfits, 5 heart CGs per romance option |

## A run: the day

| # | Screen | What it shows | Seen | Art |
|---|---|---|---|---|
| 7 | "New this run" card | Runs 1 to 4: up to 2 new systems, max 12 words each. | runs 1-4 | icon per system |
| 8 | **Dawn: chat and scene** **big** | Visual novel layer. A step chat (40 words, 2 replies) or a heart chat + scene (60 + 250 words). Talking, blinking portrait. `[ADULT SCENE]` lives here (pack only). | 1-3 per run | portraits with 8 expressions, scene backgrounds, heart CGs |
| 9 | Partner perk pick | Dawn of day 3: pick 1 of her unlocked perks. | once per run | partner portrait, 2 perk icons |
| 10 | Random event | From run 3: one card, 2 choices (Merchant, Refugees, Traitor, Envoy, A Quiet Word, An Old Friend). | 1-2 per run | 1 picture per event |
| 11 | **Day: castle + day shop** **big** | Castle health, gold. Castle tab (Treasury, Barracks, Chapel, Market, Heal Castle, Scout) and Units tab (Hire, Hang Out, bond bars). Dawn card pinned on the right: tonight's Night Effect, enemy type, last night's loss. Start Night. The castle itself shows what you built. | 3-4 per run | the castle in day light with every building at level 0/1/2, unit portraits |

## A run: the night

| # | Screen | What it shows | Seen | Art |
|---|---|---|---|---|
| 12 | Night start | Night N, Night Effect card (max 3 facts), partner on the bench. | 4 per run | weather/mood per Night Effect |
| 13 | **Prep (board)** **big** | Hex board (7 x 4 your side), bench 9, shop of 5 cards, reroll, lock, Level Up, gold, level, traits list, next wave as ghosts, "Lose = -X", timer. | 28 per run | the battlefield, unit models or sprites, shop card art, trait icons |
| 14 | **Fight** **big** | Same board, units walk and fight, health and mana bars, stars, partner heart, damage numbers, speed x1/x2. | 28 per run | unit animations, hit and spell effects |
| 15 | Fight result | 2 s: win or loss, castle damage, gold, "+1" bond banners and hearts over units. | 28 per run | small overlay |
| 16 | Midnight Bonus | Once a night: a random bonus card. | 4 per run | 1 card picture per bonus |
| 17 | **Big fight / boss intro** | Elite (nights 1, 3) or boss (nights 2, 4). Boss name, Lord Malgrave's voiced line, Bounty toggle (run 4+). | 4 per run | 3 boss portraits + models, elite marker |
| 18 | Night end | Night survived, bench sold, relic pick (1 of 2, Collector 4), "Run saved. Good place to stop." | 4 per run | relic card art (12 relics) |
| 19 | Final boss retry | Lost the night 4 boss with castle left: take damage, +10 gold, try again. | rare | reuses boss intro |

## Run end and overlays

| # | Screen | What it shows | Seen | Art |
|---|---|---|---|---|
| 20 | **Run end** | Max 5 rows: result, Unlock Points bar, gold in/out, partner's next heart, top bond gains. "More" for the rest. Hearts with no next dawn play here. | every run | win (dawn) and loss (castle falls) art |
| 21 | Pause menu | Resume, Settings, Tips, Quit to menu. | any time | UI only |
| 22 | Unit inspect | Unit card: stats, ability, traits, bond bar. | often | portrait |
| 23 | Scout view | Every wave of tonight. | some days | reuses board ghosts |
| 24 | Tutorial | Run 1 tips on top of the real screens (buy, combine, place, Midnight Bonus). | run 1 | arrows, highlight frames |

## How the screens connect

```
Title -> Run setup (partner, perk, difficulty) -> [run 1: Night 1 prep]
  Day:   Dawn (chat/scene) -> event? -> Day shop (castle) -> Start Night
  Night: Night start -> (Prep -> Fight -> Result [-> Midnight Bonus]) x 6-8 -> Big fight -> Night end (relic, Run saved)
  ... 4 nights ...
-> Run end -> Unlocks / Gallery / Title
```

## What this means for the look

- The player spends about 75% of a run on two screens: **prep** and **fight** (same place). They decide the look.
- The day castle is seen 3-4 times a run for about 2 minutes. It should feel like the same castle as the night.
- The romance layer (partner pick, dawn chats, Gallery) is 2D portraits in every direction. It must sit well next
  to the board, so the board style should be close to the portraits, not far from them.
