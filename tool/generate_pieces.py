#!/usr/bin/env python3
"""Generates the original chess piece set used by the app.

Each piece is defined once as a list of shapes on a 100x100 canvas and is
emitted in two colour schemes, so proportions are identical for both sides.

Usage: python3 tool/generate_pieces.py [output_dir]
Default output: assets/pieces/classic/
Files are named <colour><Piece>.svg, e.g. wK.svg, bN.svg.
"""
import os
import sys

# Colour schemes: fill = piece body, line = outline and inner details.
SCHEMES = {
    "w": {"fill": "#FFFDF5", "line": "#151137"},
    "b": {"fill": "#1C1747", "line": "#F6EEDB"},
}

STROKE = 4

BASE = '<rect x="24" y="80" width="52" height="10" rx="4" class="p"/>'

# Shapes are drawn in order. class "p" = filled part, "d" = detail drawn in
# the line colour, "s" = stroke-only detail line.
PIECES = {
    "P": [
        '<path class="p" d="M38 80 C38 68 42 60 44 52 L56 52 C58 60 62 68 62 80 Z"/>',
        '<rect class="p" x="36" y="46" width="28" height="8" rx="3"/>',
        '<circle class="p" cx="50" cy="33" r="13"/>',
        BASE,
    ],
    "R": [
        '<path class="p" d="M38 80 L40 46 L60 46 L62 80 Z"/>',
        '<path class="p" d="M32 42 L32 16 L41 16 L41 24 L46 24 L46 16 L54 16 '
        'L54 24 L59 24 L59 16 L68 16 L68 42 Z"/>',
        '<rect class="p" x="33" y="40" width="34" height="8" rx="2"/>',
        BASE,
    ],
    "B": [
        '<path class="p" d="M40 80 C40 70 44 62 45 56 L55 56 C56 62 60 70 60 80 Z"/>',
        '<circle class="p" cx="50" cy="11" r="5"/>',
        '<path class="p" d="M50 14 C62 24 66 34 64 42 C62 48 58 50 50 50 '
        'C42 50 38 48 36 42 C34 34 38 24 50 14 Z"/>',
        '<line class="s" x1="56" y1="26" x2="48" y2="37"/>',
        '<rect class="p" x="36" y="50" width="28" height="8" rx="3"/>',
        BASE,
    ],
    "N": [
        '<path class="p" d="M30 80 C32 66 40 58 46 50 L34 56 C28 58 22 56 21 50 '
        'L20 44 C24 34 32 26 40 20 L44 9 L50 17 C64 22 72 40 70 80 Z"/>',
        '<path class="s" d="M55 24 C63 34 66 50 64 72"/>',
        '<circle class="d" cx="38" cy="31" r="3.2"/>',
        BASE,
    ],
    "Q": [
        '<path class="p" d="M36 80 C38 72 40 64 42 60 L58 60 C60 64 62 72 64 80 Z"/>',
        '<path class="p" d="M33 56 L26 24 L37 42 L38 16 L45 38 L50 12 L55 38 '
        'L62 16 L63 42 L74 24 L67 56 Z"/>',
        '<circle class="p" cx="26" cy="22" r="3.5"/>',
        '<circle class="p" cx="38" cy="14" r="3.5"/>',
        '<circle class="p" cx="50" cy="10" r="3.5"/>',
        '<circle class="p" cx="62" cy="14" r="3.5"/>',
        '<circle class="p" cx="74" cy="22" r="3.5"/>',
        '<rect class="p" x="34" y="54" width="32" height="8" rx="3"/>',
        BASE,
    ],
    "K": [
        '<path class="p" d="M38 80 C40 70 42 62 43 58 L57 58 C58 62 60 70 62 80 Z"/>',
        '<path class="p" d="M46 6 L54 6 L54 12 L61 12 L61 20 L54 20 L54 28 '
        'L46 28 L46 20 L39 20 L39 12 L46 12 Z"/>',
        '<path class="p" d="M34 52 C30 40 32 30 40 28 L60 28 C68 30 70 40 66 52 Z"/>',
        '<rect class="p" x="34" y="52" width="32" height="8" rx="3"/>',
        BASE,
    ],
}


def render(shapes, scheme):
    fill, line = scheme["fill"], scheme["line"]
    out = []
    for s in shapes:
        if 'class="p"' in s:
            attrs = f'fill="{fill}" stroke="{line}" stroke-width="{STROKE}" stroke-linejoin="round"'
            s = s.replace('class="p"', attrs)
        elif 'class="d"' in s:
            s = s.replace('class="d"', f'fill="{line}"')
        elif 'class="s"' in s:
            attrs = (f'fill="none" stroke="{line}" stroke-width="{STROKE - 1}" '
                     'stroke-linecap="round"')
            s = s.replace('class="s"', attrs)
        out.append("  " + s)
    body = "\n".join(out)
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">\n'
        f"{body}\n</svg>\n"
    )


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "assets", "pieces", "classic")
    os.makedirs(out_dir, exist_ok=True)
    for colour, scheme in SCHEMES.items():
        for kind, shapes in PIECES.items():
            path = os.path.join(out_dir, f"{colour}{kind}.svg")
            with open(path, "w") as f:
                f.write(render(shapes, scheme))
    print(f"Wrote {len(SCHEMES) * len(PIECES)} pieces to {out_dir}")


if __name__ == "__main__":
    main()
