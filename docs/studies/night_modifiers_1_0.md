# Night modifiers for 1.0: study and room result

18 Dec 2026 · for Jorn · thread "Expand night modifiers for 1.0"

The MVP table of 8 modifiers stays as it is. This study designs the 1.0 set. The proposed GDD text is the new
section "15. From MVP to 1.0 → Night modifiers in 1.0" in docs/GDD.md (see the PR).

## How we got here

Five experts first wrote their own opinion without seeing each other (folder `round1/`):

- **TFT sets expert**: looked only at how Teamfight Tactics handles set-wide rules (Galaxies, Portals,
  Encounters, Augments, Anomalies, Charms), mostly from Riot's own "learnings" posts.
- **Roguelite designer**: Balatro boss blinds, Slay the Spire, Hades Heat, Monster Train, Risk of Rain 2.
- **Castle defense designer**: Thronefall, Kingdom Two Crowns blood moons, Frostpunk storms, Kingdom Rush.
- **Systems and economy designer**: checked every modifier against the 20 units and the 400-gold model.
- **Player and UX expert**: readability, teaching, what players call fair or unfair, heroine tie-ins.

Then all five read each other's work and voted on ten questions (folder `room/`).

## What TFT teaches (the TFT expert's main points)

- Rules shown at the start of a game worked. Hidden or surprise rules made Riot tell players to "adapt, don't
  plan", which is the opposite of what this game wants.
- Rules that crowned one trait were hated. Rules that gave a choice beat flat loot.
- Gold rules were the most loved (the free-reroll Galaxy), but rules that touched the shop core were pulled.
- Bigger effects should be rarer, never repeat in a game, and need a "never together" list.
- Riot cut Portals partly because there was too much to read for new players, and kept many games plain.

## What the room agreed (5 of 5 unless noted)

| Question | Result |
|---|---|
| Kinds | Three: **Help** (gold sun), **Twist** (blue split, both sides), **Hurt** (red spikes). Each has its own badge shape, not only a color. Mild and heavy Hurts are a hidden data flag. The castle designer's art places stay: Twists as weather, Hurts as siege props in the tree line, Helps inside the castle. |
| Hard nights | One **heavy Hurt shown on the run map from day 1**, plus one **Twist** the Watchtower scouts. Never two plain Hurts (that was the "Balatro Wall" problem: a pure stat check with no answer). |
| Tonight shown free | Yes. The Watchtower sells the nights ahead. The GDD's "(if scouted)" for tonight was fixed in the same PR. |
| Player choice | One Watchtower level 3 buy, **Read the signs**: 6 gold, once a run, rerolls one normal night ahead. Dares stay after 1.0 (already in the "After 1.0" list). The strike-one-of-three idea was dropped (too much to read on the hardest night). |
| Pool | About 22-23, plus heroine nights. Runs 1-2 use a starter six. New ones come with castle levels, at most two "New" per run, and no Hurt before its answer can be built. |
| Heroine nights | In, but small: at most one a run, normal nights only, never a Hurt, dawn talk win or lose, no penalty if you don't own her. Four heroines for 1.0. |
| Gold rules | Allowed with caps: at most 10 gold a night, nights 2-6 only. Never shop odds, copy pool, shop slots, Keep price, Savings or Interest. |
| Weight W | Yes: a hidden number per modifier, "like giving the enemy W% more budget". The bots measure it, and the pick rules use it. |
| Difficulty 4 | Replace "a third modifier on hard nights" with "the hard night's Twist becomes a mild Hurt". The screen never shows more than two. |
| Tags | Write rules against tags (burn, heal, shield, ranged, melee, ability), never trait names, so the trait rework can't break them. |

## Things only one expert caught (all folded into the GDD text)

- **Elite doubling** (roguelite): the elite fight doubles the enemy type rule. Modifiers must not double too,
  or War drums plus Raiders reaches +80% attack speed.
- **Enemy count and budget** (systems): any modifier that changes enemy count must say where the budget goes.
  Old Siege ladders hit hard on night 3 and did almost nothing on night 8, so it now adds 10% budget too.
- **Buys copied by Helps** (TFT): Market day and Supply wagon did the Trader's job for free. Helps that touch a
  buy now make it cheaper, not free.
- **Difficulty clash** (castle): "rerolls cost 1" undoes difficulty 3. Price rules are written as changes.
- **Weather and readability** (UX): no full-screen flashes, never cover units or bars, and a full / light / off
  setting.
- **Fog was a hidden Cleric tax** (systems): the five range-2 healers became melee. Fog now only hits range 4+.

## What we cut and why

| Idea | Why it's out |
|---|---|
| Turncoats (enemies get your biggest trait) | Reads your board; you can't answer it because the army carries over. |
| Old Blood (1-2 costs +20%) | About W −30 on night 2, five times a normal Help. |
| Starfall (+50 mana at start) | 1-costs cast almost at once; the fight is decided in two seconds. |
| Volunteers (free copies per win) | Breaks the copy pool. |
| Sellswords (6th shop slot) | Touches the shop core. |
| Market day (rerolls cost 1) | Copies the Trader buy and undoes difficulty 3. |
| Narrow pass (closed board columns) | Needs pathing work, and the board stays fixed. |
| Thunder / Storm | Costs more to make and risks flashes; may come back after 1.0. |
| Thin Ranks | Math shows it's nearly no change at team size 8. |
| Dares | Already in "After 1.0". |

## For the traits thread

Modifiers that touch traits do it through tags: Rain and Fire arrows (burn), Holy night (heal, shield),
Clear sky and Fog (ranged), Frost (ability). The heroine nights name units, not traits. Sent to thread
"Expand traits beyond the MVP".

## Sources

TFT (Riot): Galaxies learnings https://teamfighttactics.leagueoflegends.com/en-us/news/dev/dev-teamfight-tactics-galaxies-learnings/ ·
end of mid-sets https://teamfighttactics.leagueoflegends.com/en-ph/news/dev/talking-tactics-reflecting-on-the-end-of-mid-sets/ ·
Into the Arcane learnings https://teamfighttactics.leagueoflegends.com/en-gb/news/dev/dev-tft-into-the-arcane-learnings ·
Cyber City learnings https://teamfighttactics.leagueoflegends.com/en-au/news/dev/dev-tft-cyber-city-learnings ·
Magic n' Mayhem learnings https://teamfighttactics.leagueoflegends.com/en-au/news/dev/dev-tft-magic-n-mayhem-learnings/ ·
Encounters https://teamfighttactics.leagueoflegends.com/en-au/news/game-updates/a-new-mechanic-to-encounter/ ·
Runeterra Reforged (Portals) https://teamfighttactics.leagueoflegends.com/en-gb/news/game-updates/runeterra-reforged-mechanics-overview ·
Augments https://dotesports.com/tft/news/how-tft-hextech-augments-work-full-list-and-updates ·
Set 13 Anomalies https://mobalytics.gg/blog/tft/set-13-guide-anomalies/

Other games: Hearthstone Battlegrounds Anomalies https://hearthstone.wiki.gg/wiki/Battlegrounds/Anomaly ·
Balatro boss blinds https://twinfinite.net/guides/all-balatro-boss-blinds-ranked-from-big-win-to-fold-immediately/ ·
Hades Heat https://www.rpgsite.net/feature/10287-hades-pact-of-punishment-heat-modifiers-and-how-to-maximize-your-rewards ·
Slay the Spire elites https://slaythespire.wiki.gg/wiki/Elites · Risk of Rain 2 Artifacts https://riskofrain2.wiki.gg/wiki/Artifacts ·
Kingdom Two Crowns waves https://kingdomthegame.fandom.com/wiki/Waves · Kingdom Rush Iron Challenge https://kingdomrushtd.fandom.com/wiki/Iron_Challenge ·
Frostpunk storm https://primagames.com/tips/frostpunk-how-survive-storm · Thronefall https://www.newgamenetwork.com/article/2820/thronefall-review

All other links are in the round 1 files.
