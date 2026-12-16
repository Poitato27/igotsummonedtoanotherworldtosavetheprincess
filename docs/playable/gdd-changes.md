# Playable build: proposed GDD text

These are applied in GDD v1.7 (`gdd/GDD_v1.7.md` in the project files).

## §9 Art and voice pipeline: new and changed bullets

> - **The fight board is 3D**, like TFT: a hex board (1 hex = 1 m from centre to corner), your half near a
>   fixed high camera, the bench in front. Day screens, chats and the Gallery stay 2D art.
> - **Units are 3D models** (yours, enemies, elites, bosses, the partner): one `.glb` per unit at
>   `art/units3d/<id>/<id>.glb`, 1.6–1.9 m tall (big units up to 2.6 m), origin at the feet, Godot humanoid
>   bone names, and the animations idle, walk, attack (hit at 50%), cast, hit, die, victory (stunned optional).
>   Budget: 10k triangles (romance options 15k, bosses 25k), 1 material, no light painted into the texture.
>   Contract: `docs/pipelines/unit-models.md`. Check: `tools/art/check_unit_model.gd`.
> - **Unit model pipeline:** concept (Illustrious, the unit's tags and seed) → klein studio shot → TRELLIS.2
>   template → Blender cleanup, rig and animations → `.glb`. TRELLIS.2 output is a starting shape, not a
>   game model.
> - **Stand-ins:** until a unit's `.glb` exists, the game builds a simple stand-in in code (body, head, role
>   prop, colors). Nothing waits on art.
> - **Readability on the board:** star pips, the cost-colored base ring, the partner ♥ and the elite "!" are
>   drawn over the models, with health and mana bars. Units are drawn at 1.3× file size.
> - **UI look:** Cinzel headings, Alegreya Sans text (OFL), hand-made SVG icons (gold, castle, level, reroll,
>   lock, star, one per trait). Panels are dark with a gold edge. Shop cards show a 3D picture of the unit.

Replace in the "Units" bullet: "The 4 enemy types and 3 bosses are klein recolors and props on one shared
enemy set" → "The 4 enemy types are color tints on the shared enemy models; the 3 bosses get their own models."

## §11 Milestones: new step between M2a and M2b

> 3. **Playable build.** Build: the 3D hex board and TFT camera, unit models with code-made stand-ins and the
>    model contract and checker, the themed UI (fonts, icons, HUD, shop cards, menus with mouse), and a
>    tutorial night that walks a new player through buying, traits, placing, fighting, combining, the bench,
>    Level Up, reroll, selling and the Midnight Bonus. **Done when:** a new player finishes the tutorial
>    without help, and this is the first build that goes to Jorn to play.

## §12 Decisions log

> - D80 (Jorn, 16 Dec): no build goes to Jorn until it has 3D models, a proper UI and a tutorial. The board
>   is 3D like TFT; real unit models come from the dev PC pipeline; stand-ins until then.
