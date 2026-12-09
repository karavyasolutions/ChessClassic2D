#!/usr/bin/env python3
"""Generates the original chess piece sets used by the app.

Each piece is defined once as a list of shapes on a 100x100 canvas and is
emitted in two colour schemes, so proportions are identical for both sides.

Sets:
  classic   flat, bold outline (Neon, Ocean, Mint, Classic, Midnight Glass)
  staunton  turned-wood look: two-tier base, collars, shaded boxwood and
            ebony (Walnut, Marble, Tournament)

Usage: python3 tool/generate_pieces.py [set ...]
Default: every set, into assets/pieces/<set>/.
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


# ------------------------------------------------------------- staunton
#
# Shaded like turned wood: each filled part gets a horizontal gradient that
# is lightest a third of the way across, so the piece reads as round.
# Black pieces keep a light rim so they stand out on dark squares.

ST_SCHEMES = {
    "w": {"stops": ("#E9CF9F", "#FFF7E6", "#C49A5E"), "line": "#3B2412", "detail": "#7A5530"},
    "b": {"stops": ("#3A2C24", "#6E5A4C", "#120C09"), "line": "#E8D5B5", "detail": "#C9AF8A"},
}

ST_STROKE = 2.6

ST_BASE = [
    '<ellipse class="shadow" cx="50" cy="92" rx="30" ry="3"/>',
    '<rect class="p" x="22" y="83" width="56" height="8" rx="3"/>',
    '<rect class="p" x="28" y="77" width="44" height="7" rx="3"/>',
]

ST_PIECES = {
    "P": [
        '<path class="p" d="M37 78 C38 70 42 64 44 58 L56 58 C58 64 62 70 63 78 Z"/>',
        '<ellipse class="p" cx="50" cy="57" rx="13" ry="4"/>',
        '<circle class="p" cx="50" cy="41" r="12"/>',
        '<path class="h" d="M43 35 C45 32 47 31 49 31"/>',
    ],
    "R": [
        '<path class="p" d="M35 78 L39 46 L61 46 L65 78 Z"/>',
        '<ellipse class="p" cx="50" cy="45" rx="17" ry="4"/>',
        '<path class="p" d="M31 42 L31 19 L40 19 L40 26 L46 26 L46 19 L54 19 '
        'L54 26 L60 26 L60 19 L69 19 L69 42 Z"/>',
        '<line class="s" x1="33" y1="33" x2="67" y2="33"/>',
        '<line class="s" x1="40" y1="64" x2="60" y2="64"/>',
    ],
    "B": [
        '<path class="p" d="M38 78 C40 69 44 63 45 59 L55 59 C56 63 60 69 62 78 Z"/>',
        '<ellipse class="p" cx="50" cy="58" rx="13" ry="4"/>',
        '<ellipse class="p" cx="50" cy="53" rx="9" ry="3"/>',
        '<path class="p" d="M50 16 C61 25 65 35 63 43 C61 49 57 51 50 51 '
        'C43 51 39 49 37 43 C35 35 39 25 50 16 Z"/>',
        '<line class="s" x1="56" y1="27" x2="48" y2="38"/>',
        '<circle class="p" cx="50" cy="12" r="4.5"/>',
    ],
    "N": [
        '<path class="p" d="M31 78 C32 66 40 58 46 52 C40 54 34 57 29 56 '
        'C24 55 21 51 22 46 C24 39 30 33 36 27 C38 22 40 17 42 11 L47 18 '
        'C50 16 54 15 57 16 C67 21 72 36 70 78 Z"/>',
        '<path class="s" d="M58 21 C66 32 68 48 66 72"/>',
        '<path class="s" d="M23 51 L30 52"/>',
        '<circle class="d" cx="40" cy="30" r="2.8"/>',
        '<circle class="d" cx="26.5" cy="46.5" r="1.5"/>',
    ],
    "Q": [
        '<path class="p" d="M37 78 C39 70 41 65 43 61 L57 61 C59 65 61 70 63 78 Z"/>',
        '<ellipse class="p" cx="50" cy="60" rx="15" ry="4"/>',
        '<path class="p" d="M34 56 L27 27 L38 41 L40 20 L46 38 L50 16 L54 38 '
        'L60 20 L62 41 L73 27 L66 56 Z"/>',
        '<circle class="p" cx="27" cy="25" r="3.5"/>',
        '<circle class="p" cx="40" cy="18" r="3.5"/>',
        '<circle class="p" cx="50" cy="13" r="3.5"/>',
        '<circle class="p" cx="60" cy="18" r="3.5"/>',
        '<circle class="p" cx="73" cy="25" r="3.5"/>',
        '<rect class="p" x="33" y="52" width="34" height="6" rx="3"/>',
    ],
    "K": [
        '<path class="p" d="M37 78 C39 70 41 65 43 61 L57 61 C59 65 61 70 63 78 Z"/>',
        '<ellipse class="p" cx="50" cy="60" rx="15" ry="4"/>',
        '<path class="p" d="M34 55 C30 43 33 33 41 31 L59 31 C67 33 70 43 66 55 Z"/>',
        '<rect class="p" x="33" y="52" width="34" height="6" rx="3"/>',
        '<path class="p" d="M46 6 L54 6 L54 12 L60 12 L60 19 L54 19 L54 31 '
        'L46 31 L46 19 L40 19 L40 12 L46 12 Z"/>',
        '<line class="s" x1="38" y1="42" x2="62" y2="42"/>',
    ],
}


def render_staunton(shapes, scheme, gid):
    a, b, c = scheme["stops"]
    line, detail = scheme["line"], scheme["detail"]
    out = [
        "  <defs>",
        f'    <linearGradient id="{gid}" x1="0" y1="0" x2="1" y2="0" gradientUnits="objectBoundingBox">',
        f'      <stop offset="0" stop-color="{a}"/>',
        f'      <stop offset="0.35" stop-color="{b}"/>',
        f'      <stop offset="1" stop-color="{c}"/>',
        "    </linearGradient>",
        "  </defs>",
    ]
    for s in ST_BASE[:1] + shapes[:1] + ST_BASE[1:] + shapes[1:]:
        if 'class="shadow"' in s:
            s = s.replace('class="shadow"', 'fill="#000000" fill-opacity="0.22"')
        elif 'class="p"' in s:
            attrs = (f'fill="url(#{gid})" stroke="{line}" stroke-width="{ST_STROKE}" '
                     'stroke-linejoin="round"')
            s = s.replace('class="p"', attrs)
        elif 'class="d"' in s:
            s = s.replace('class="d"', f'fill="{line}"')
        elif 'class="s"' in s:
            attrs = f'fill="none" stroke="{detail}" stroke-width="2" stroke-linecap="round"'
            s = s.replace('class="s"', attrs)
        elif 'class="h"' in s:
            attrs = ('fill="none" stroke="#FFFFFF" stroke-opacity="0.55" stroke-width="2.2" '
                     'stroke-linecap="round"')
            s = s.replace('class="h"', attrs)
        out.append("  " + s)
    body = "\n".join(out)
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">\n'
        f"{body}\n</svg>\n"
    )


def write_set(name, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    if name == "classic":
        schemes, pieces = SCHEMES, PIECES
        make = lambda shapes, scheme, colour, kind: render(shapes, scheme)
    elif name == "staunton":
        schemes, pieces = ST_SCHEMES, ST_PIECES
        make = lambda shapes, scheme, colour, kind: render_staunton(shapes, scheme, f"g{colour}{kind}")
    else:
        raise SystemExit(f"unknown set: {name}")
    for colour, scheme in schemes.items():
        for kind, shapes in pieces.items():
            with open(os.path.join(out_dir, f"{colour}{kind}.svg"), "w") as f:
                f.write(make(shapes, scheme, colour, kind))
    print(f"Wrote {len(schemes) * len(pieces)} pieces to {out_dir}")


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for name in sys.argv[1:] or ["classic", "staunton"]:
        write_set(name, os.path.join(root, "assets", "pieces", name))


if __name__ == "__main__":
    main()
