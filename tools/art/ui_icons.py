r"""Writes the UI icons as SVG files to art/ui/drawn/icons/ (hand-made shapes, no generation record needed).
Godot imports SVG by itself. Run again after changing a shape:

  python3 tools/art/ui_icons.py
"""
from __future__ import annotations

from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "art" / "ui" / "drawn" / "icons"

GOLD = "#f2c14e"
GOLD_DK = "#8a5a12"
INK = "#1b1410"
PARCH = "#f3e7cc"
RED = "#d9463b"
PINK = "#ff6f9a"
STEEL = "#c9d3de"
STEEL_DK = "#5d6b7a"
WOOD = "#9a6534"
BLUE = "#7fb2ff"
GREEN = "#7fd27a"
FIRE = "#ff8a2a"
FIRE_IN = "#ffd35a"
PURPLE = "#b48cff"

S = 'stroke="{c}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"'


def st(c: str = INK, w: float = 3) -> str:
    return S.format(c=c, w=w)


ICONS: dict[str, str] = {
    # Money and stats
    "gold": f'<circle cx="32" cy="32" r="24" fill="{GOLD}" {st(GOLD_DK, 4)}/>'
            f'<circle cx="32" cy="32" r="15" fill="none" {st(GOLD_DK, 3)}/>'
            f'<path d="M27 24h8a5 5 0 0 1 0 10h-6a5 5 0 0 0 0 10h8M32 20v28" fill="none" {st(GOLD_DK, 3.5)}/>',
    "heart": f'<path d="M32 54 C10 38 6 28 10 19 C14 10 27 9 32 20 C37 9 50 10 54 19 C58 28 54 38 32 54Z" fill="{RED}" {st(INK, 3.5)}/>'
             f'<path d="M17 22 C19 17 24 16 26 19" fill="none" {st("#ffb0a8", 3)}/>',
    "partner": f'<path d="M32 54 C10 38 6 28 10 19 C14 10 27 9 32 20 C37 9 50 10 54 19 C58 28 54 38 32 54Z" fill="{PINK}" {st(INK, 3.5)}/>'
               f'<path d="M17 22 C19 17 24 16 26 19" fill="none" {st("#ffd0de", 3)}/>',
    "castle": f'<path d="M10 56V24h8v6h6v-6h6v6h4v-6h6v6h6v-6h8v32Z" fill="{STEEL}" {st(INK, 3.5)}/>'
              f'<path d="M26 56V44a6 6 0 0 1 12 0v12" fill="{STEEL_DK}" {st(INK, 3)}/>'
              f'<path d="M32 24V8l12 4-12 4" fill="{RED}" {st(INK, 2.5)}/>',
    "level": f'<path d="M12 46 L32 26 L52 46" fill="none" {st(INK, 12)}/>'
             f'<path d="M12 46 L32 26 L52 46" fill="none" {st(GREEN, 7)}/>'
             f'<path d="M12 30 L32 10 L52 30" fill="none" {st(INK, 12)}/>'
             f'<path d="M12 30 L32 10 L52 30" fill="none" {st(GREEN, 7)}/>',
    "reroll": f'<path d="M50 30 A18 18 0 1 0 44 46" fill="none" {st(INK, 11)}/>'
              f'<path d="M50 30 A18 18 0 1 0 44 46" fill="none" {st(BLUE, 6)}/>'
              f'<path d="M40 30 L56 28 L52 12 Z" fill="{BLUE}" {st(INK, 3)}/>',
    "lock": f'<path d="M20 28 V20 a12 12 0 0 1 24 0 V28" fill="none" {st(INK, 10)}/>'
            f'<path d="M20 28 V20 a12 12 0 0 1 24 0 V28" fill="none" {st(STEEL, 5)}/>'
            f'<rect x="12" y="28" width="40" height="28" rx="5" fill="{GOLD}" {st(INK, 3.5)}/>'
            f'<circle cx="32" cy="40" r="4" fill="{INK}"/><path d="M32 42v8" {st(INK, 4)}/>',
    "unlock": f'<path d="M20 28 V20 a12 12 0 0 1 23 -4" fill="none" {st(INK, 10)}/>'
              f'<path d="M20 28 V20 a12 12 0 0 1 23 -4" fill="none" {st(STEEL, 5)}/>'
              f'<rect x="12" y="28" width="40" height="28" rx="5" fill="{STEEL_DK}" {st(INK, 3.5)}/>'
              f'<circle cx="32" cy="40" r="4" fill="{INK}"/><path d="M32 42v8" {st(INK, 4)}/>',
    "star": f'<path d="M32 6 L39 24 L58 24 L43 36 L49 56 L32 44 L15 56 L21 36 L6 24 L25 24 Z" fill="{GOLD}" {st(INK, 3.5)}/>',
    "clock": f'<circle cx="32" cy="32" r="24" fill="{PARCH}" {st(INK, 4)}/><path d="M32 18v15l10 7" fill="none" {st(INK, 4.5)}/>',
    "moon": f'<path d="M42 8 A24 24 0 1 0 56 42 A19 19 0 1 1 42 8Z" fill="{PARCH}" {st(INK, 3.5)}/>',
    "skull": f'<path d="M12 30 a20 20 0 0 1 40 0 v8 l-6 4 v10 h-28 v-10 l-6 -4Z" fill="{PARCH}" {st(INK, 3.5)}/>'
             f'<circle cx="24" cy="32" r="5" fill="{INK}"/><circle cx="40" cy="32" r="5" fill="{INK}"/>'
             f'<path d="M29 46v6M35 46v6" {st(INK, 3)}/>',
    "elite": f'<path d="M32 6 L58 54 H6 Z" fill="{GOLD}" {st(INK, 4)}/><path d="M32 22v16" {st(INK, 6)}/><circle cx="32" cy="46" r="3.5" fill="{INK}"/>',
    "sword": f'<path d="M46 8 L56 8 L56 18 L28 46 L18 36 Z" fill="{STEEL}" {st(INK, 3.5)}/>'
             f'<path d="M14 32 L32 50" {st(INK, 9)}/><path d="M14 32 L32 50" {st(GOLD, 4.5)}/>'
             f'<path d="M20 44 L10 54" {st(INK, 8)}/><path d="M20 44 L10 54" {st(WOOD, 4)}/>',
    "speed": f'<path d="M10 14 L32 32 L10 50 Z M32 14 L54 32 L32 50 Z" fill="{GOLD}" {st(INK, 3.5)}/>',
    "info": f'<circle cx="32" cy="32" r="24" fill="{BLUE}" {st(INK, 4)}/><path d="M32 28v16" {st(INK, 6)}/><circle cx="32" cy="19" r="3.5" fill="{INK}"/>',
    # Traits
    "trait_knight": f'<path d="M14 54 V28 a18 18 0 0 1 36 0 V54 Z" fill="{STEEL}" {st(INK, 3.5)}/>'
                    f'<path d="M20 34 H44" {st(INK, 5)}/><path d="M32 34 V50" {st(INK, 3)}/>'
                    f'<path d="M32 10 C38 2 48 4 50 10" fill="none" {st(RED, 4)}/>',
    "trait_archer": f'<path d="M18 8 C46 14 46 50 18 56" fill="none" {st(INK, 8)}/><path d="M18 8 C46 14 46 50 18 56" fill="none" {st(WOOD, 4.5)}/>'
                    f'<path d="M18 8 V56" {st(PARCH, 2)}/><path d="M12 32 H56" {st(INK, 3.5)}/>'
                    f'<path d="M56 32 L48 27 L48 37 Z" fill="{STEEL}" {st(INK, 2.5)}/><path d="M12 32 L8 27 M12 32 L8 37" {st(RED, 3)}/>',
    "trait_mage": f'<path d="M20 58 L40 20" {st(INK, 8)}/><path d="M20 58 L40 20" {st(WOOD, 4)}/>'
                  f'<path d="M44 4 L47 14 L57 16 L47 19 L44 29 L41 19 L31 16 L41 14 Z" fill="{PURPLE}" {st(INK, 2.5)}/>',
    "trait_cleric": f'<path d="M26 8 H38 V24 H54 V36 H38 V58 H26 V36 H10 V24 H26 Z" fill="{PARCH}" {st(INK, 3.5)}/>'
                    f'<path d="M32 14 V52 M16 30 H48" {st(GOLD, 2.5)}/>',
    "trait_rogue": f'<path d="M50 6 L56 12 L30 42 L22 34 Z" fill="{STEEL}" {st(INK, 3.5)}/>'
                   f'<path d="M16 30 L34 48" {st(INK, 7)}/><path d="M24 40 L10 54" {st(INK, 8)}/><path d="M24 40 L10 54" {st("#4a4a6a", 4)}/>',
    "trait_royal_guard": f'<path d="M8 50 L12 18 L24 32 L32 12 L40 32 L52 18 L56 50 Z" fill="{GOLD}" {st(INK, 3.5)}/>'
                         f'<path d="M8 50 H56" {st(INK, 4)}/><circle cx="32" cy="40" r="4" fill="{RED}" {st(INK, 2)}/>',
    "trait_order_of_the_flame": f'<path d="M32 58 C14 56 10 40 18 28 C20 36 24 38 26 36 C22 24 28 12 38 6 C36 18 50 24 50 40 C50 52 42 58 32 58Z" fill="{FIRE}" {st(INK, 3.5)}/>'
                                f'<path d="M32 54 C24 52 22 44 27 38 C28 42 31 43 32 42 C31 36 34 32 38 29 C38 36 44 40 42 47 C41 51 37 54 32 54Z" fill="{FIRE_IN}"/>',
    "trait_elven": f'<path d="M12 52 C10 26 30 8 56 8 C56 34 38 54 12 52Z" fill="{GREEN}" {st(INK, 3.5)}/>'
                   f'<path d="M12 52 C24 40 36 28 48 16" fill="none" {st(INK, 3)}/>',
}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, body in ICONS.items():
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{body}</svg>\n'
        (OUT / f"{name}.svg").write_text(svg, encoding="utf-8")
    print(f"{len(ICONS)} icons -> {OUT}")


if __name__ == "__main__":
    main()
