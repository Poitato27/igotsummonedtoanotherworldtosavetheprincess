# GDD changes from the writing pass

Against GDD v1.5. Jorn's rule: no open questions, so each one is answered here with proposed text.

## §4 "Unit counts": add the unit list (new table after the counts table)

**All 28 units** (names and bios in `writing/roster.csv`):

| Cost | Run 1 (18) | Unlocks (8 + 2 free after run 1) |
|---|---|---|
| 1 | Gate Warden ♥, Gate Spearman (RG Knight), Flame Squire (Flame Knight), Castle Archer (RG Archer), Flame Acolyte (Flame Cleric) | Elven Ranger (Elven Archer, free after run 1), Castle Spy (RG Rogue), Elven Knife Dancer (Elven Rogue) |
| 2 | Royal Physician ♥, Wildfire Scout ♥, Shieldbearer (RG Knight), Ember Archer (Flame Archer) | Elven Druid (Elven Cleric, free after run 1), Smoke Runner (Flame Rogue), Elven Spellsinger (Elven Mage) |
| 3 | Knight-Commander ♥, Court Mage ♥, Mercenary Captain ♥, Battle Priest (RG Cleric) | Elven Blademaster (Elven Rogue), Crossbow Captain (RG Archer) |
| 4 | Flame Spellblade ♥, Royal Champion (RG Knight), Pyromancer (Flame Mage) | Moonbow (Elven Archer) |
| 5 | Winter Duchess ♥, High Priestess of the Flame (Flame Cleric) | Spymaster (RG Rogue) |

Checks (all pass, `tools/writing/check.py`): each starter trait is on 4+ run-1 units with 2+ costing 1-2
(Knight 8/3, Archer 5/4, Mage 7/3, Cleric 6/2, Royal Guard 10/5, Flame 8/4); Rogue (5, 3 cheap) and Elven
(6, 4 cheap) only on unlocks, so both turn on through unlocks. 16 women, 4 men among the normal units.

## §7 "The 8 romance options": add a Name column

Isolde Varn (Knight-Commander), Maren Ashby (Court Mage), Greta Rook (Mercenary Captain), Elodie Marsh (Royal
Physician), Seraphine "Sera" Vale (Flame Spellblade), Wren Halloway (Gate Warden), Kestrel "Kes" Dunmore
(Wildfire Scout), Astrid of Eastmarch (Winter Duchess). The 3 "(working)" personalities are kept as written.

## §7 "Who you are": add one sentence

"You came from far away (the working title's 'summoned to another world') and took the job. Nobody makes a big
deal of it." No princess character is added: the title is a working title, and the GDD has no princess.

## §7 "Lines": enemy leader name

"One named enemy leader" becomes "**Lord Malgrave**, the enemy leader". The 3 bosses: night 2 is **Brannoc the
Ram** or **Vex the Night Hunter**, night 4 is **Lord Malgrave** himself.

## §7 "Lines": exact voiced keys (replaces the per-option count sentence)

Per romance option 28 voiced lines: dawn 9 (3 per set), end of night 6, Hang Out 6, "the gate fell" 1, run end 2,
A Quiet Word 2, An Old Friend 2. Keys are in `tools/voice/bark_keys.toml`. Enemy leader: 3 boss lines + 8 Heart 3
lines (11).

## §7 "Every stage has a chat": the chat shape

A chat is: the unit's text (with an optional stage note), 2 player replies (max 12 words, both fine) and the
unit's short answer to each (max 20 words). Every heart has a SFW scene setup and an `[ADULT SCENE]` placeholder;
hearts 1-2 are a talk and a first kiss, heart 3 is the first night together.

## §9 "Voice": ages

Voice descriptions use the GDD ages (the old pipeline file had 34 / 29 / 38 for #1-#3; now 31 / 27 / 33).
