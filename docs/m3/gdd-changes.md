# M3 part 1: proposed GDD text

## §5 Day: add under "Random events"

> - Each event happens at most once a run.
> - A Quiet Word: reply A gives +2 gold after fight 1; reply B gives 1 free reroll tonight.
> - An event is not offered if its paid option would do nothing (Travelling Merchant at start level 7,
>   Refugees with no 2-cost unit tonight, Envoy with no other legal Night Effect).

## §5 Day: add under "Day shop details"

> - **Hang Out with a unit that is not in tonight's units:** it takes the place of the last unit of the same
>   cost that no buy needs (tonight's list stays 5/4/4/3/2 by cost).
> - **Refugees** put their unit on tonight's bench like a Hire. It doesn't count toward the 2 Hires a day.

## §3 Gold: change "Night pay" bullet to

> - **Night pay:** +8 gold at the start of every night, night 1 too (+13 with Treasury level 1, +18 with level 2).

## §4 Relics: add

> - Relics in M3: only the 4 run-1 relics (all runs pick from these until M4 adds the other 4).
> - The relic pick happens at the start of the next day screen, before "Run saved" and the dawn.

## §7 Scenes and the Gallery: add

> - A step chat skipped with B counts as played; it stays in the Gallery.
> - Until bosses exist (M4), Heart 5 needs 100 points only.

## §10 Controls: add under "Remap every button"

> - One button per action and device. A button that is already used swaps with the old one (the
>   warning says what moved), so every action always has a button. The left stick is not remapped.
> - Every button name in the HUD, the tutorial and the tips follows the player's map.

## §7 First run: add

> - Night 1 tips show for 5 s in the message box and never wait for a press (an A press to close
>   would eat a buy). Max 1 tip per prep or Midnight Bonus screen. All tips are on the Tips page.

## §10 Language: change "All UI text and lines are in a string table from M3" to

> - All written text (lines, chats, cards, tips) is in `writing/*.csv`. UI labels stay in code until
>   the first translation; the banned-word check reads both, so nothing slips through.

## §7 Partner perks: change the example to

> - Knight-Commander: *Front Oath*, Isolde in the front row: +25% health (her only; counts toward the
>   +30% limit). *Last Stand*, once a fight, when Isolde drops under 30% health she takes 40% less
>   damage for 3 s.
> - The pick shows only open perks. No open perk on day 3: no pick that run. The perk works from
>   night 3. Heart 4 needs Heart 3 first, so its challenge comes before the second perk.

