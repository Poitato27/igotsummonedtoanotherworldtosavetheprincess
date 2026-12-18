# Game text

Text that the game picks at run time. Plain JSON, so Godot loads it with
`JSON.parse_string(FileAccess.get_file_as_string(path))` and it doesn't get imported as a translation.
Every word follows [`docs/WRITING_STYLE.md`](../../../docs/WRITING_STYLE.md).
`python tools/writing/check_text.py` checks both files (CI runs it).

## `advisor_tips.json`: the advisor's tip on the day screen

At the start of a run you pick one of the 8 heroines as your advisor (GDD section 4). Every day she gives one
tip about tonight in the speech bubble next to her on the wall (GDD section 6).

- `tips.<heroine id>.<key>` is a list of texts. Heroine ids match the unit ids (`isolde`, `maren`, `greta`,
  `elodie`, `sera`, `wren`, `kes`, `astrid`). Every heroine has every key.
- `keys` lists every key in order, with its `group` and when it matches (`when`).

**How the game picks today's tip:**

1. Go through the `must` keys in the order they're listed. The first one that matches is today's tip.
2. If no `must` key matches, collect every `pool` key that matches today and pick one with the run's random
   numbers. Don't pick the key she used yesterday unless it's the only one that matches.
3. A key can have more than one text. A text with `needs` only counts when that buy is in **Ready to buy**
   today (the building is built, at the right level, and the buy isn't resting). Pick one of the usable texts
   at random. Every key has at least one text without `needs`, so there's always one to use.
4. On a normal night the enemy type key always matches, so step 2 never comes up empty.

The tip is picked once at dawn and stays the same for that day, even if you buy things.

## `short_evenings.json`: Hang Out with nothing ready

When you Hang Out with a unit and she has no heart ready, and you don't pick a favorite moment, the game plays
a short evening (GDD section 8): text on a dark screen, no art, no voice, then the +6 bond.

- One shared pool of 12 for every unit, heroine or not.
- `{name}` is the unit's short name. The texts never use he or she, so they work for every unit.
- Each entry in `lines` is one click.
- Pick at random, but not one this unit has seen in its last 3 Hang Outs.

## `advisors.json`: the Start a run screen

- `intro` is the line at the top of the advisor pick: what an advisor is and why you'd pick one.
- `heroines.<id>` is the "why pick her" line shown next to her picture when she's selected.
