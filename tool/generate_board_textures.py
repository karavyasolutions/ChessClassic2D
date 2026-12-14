#!/usr/bin/env python3
"""Generates the original textured board images used by the board themes.

Every texture is synthesised from random noise with a fixed seed, so the
output is reproducible and there is nothing third-party to license.

Each board is one 1024x1024 image (8x8 squares of 128 px, a1 dark), drawn
under the pieces and highlights. Frames are separate tileable images.

Usage: python3 tool/generate_board_textures.py [output_dir]
Default output: assets/boards/
Needs Pillow only.
"""
import math
import os
import random
import sys

from PIL import Image, ImageFilter

SIZE = 1024
SQ = SIZE // 8


# ---------------------------------------------------------------- helpers

def smooth_noise(w, h, cells_x, cells_y, rng):
    """Value noise in 0..1: random cells upscaled with bicubic smoothing."""
    small = Image.new("L", (cells_x, cells_y))
    small.putdata([rng.randrange(256) for _ in range(cells_x * cells_y)])
    big = small.resize((w, h), Image.BICUBIC)
    return [v / 255 for v in big.getdata()]


def turbulence(w, h, rng, octaves=((8, 1.0), (16, 0.5), (32, 0.25), (64, 0.125))):
    layers = [smooth_noise(w, h, c, c, rng) for c, _ in octaves]
    total = sum(a for _, a in octaves)
    out = [0.0] * (w * h)
    for layer, (_, amp) in zip(layers, octaves):
        for i, v in enumerate(layer):
            out[i] += v * amp
    return [v / total for v in out]


def fibres(w, h, rng, vertical=True):
    """Fine streaks along the grain: noise stretched along one axis."""
    if vertical:
        small = Image.new("L", (w // 2, 24))
        small.putdata([rng.randrange(256) for _ in range((w // 2) * 24)])
    else:
        small = Image.new("L", (24, h // 2))
        small.putdata([rng.randrange(256) for _ in range((h // 2) * 24)])
    return [v / 255 for v in small.resize((w, h), Image.BICUBIC).getdata()]


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def clamp01(v):
    return 0.0 if v < 0 else 1.0 if v > 1 else v


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def to_image(pixels, w, h):
    img = Image.new("RGB", (w, h))
    img.putdata([tuple(int(round(c)) for c in p) for p in pixels])
    return img


def is_light(col, row):
    # row 0 is the top of the image (rank 8); a1 (col 0, row 7) is dark.
    return (col + row) % 2 == 0


# ------------------------------------------------------------------- wood

def wood_field(w, h, rng, period, light, dark, fibre_amt=0.18, warp_amt=0.9):
    """Wood with the grain running vertically, as a list of RGB tuples.

    The warp changes slowly along the grain and a little faster across it,
    so the lines stay nearly straight and drift gently, like sawn timber.
    """
    slow = smooth_noise(w, h, 5, 2, rng)
    wobble = smooth_noise(w, h, 9, 5, rng)
    warp = [a * 0.8 + b * 0.2 for a, b in zip(slow, wobble)]
    fib = fibres(w, h, rng)
    phase = rng.random() * 10
    out = []
    for y in range(h):
        for x in range(w):
            i = y * w + x
            t = x / period + warp[i] * warp_amt + phase
            ring = (math.sin(t * 2 * math.pi) + 1) / 2
            ring = ring ** 4  # narrow dark late-wood lines
            v = clamp01(0.22 + ring * 0.5 + (warp[i] - 0.5) * 0.25 + (fib[i] - 0.5) * fibre_amt * 2)
            out.append(lerp(light, dark, v))
    return out


def wood_board(light_pair, dark_pair, seed):
    rng = random.Random(seed)
    # One plank per colour, cut into squares at different offsets so each
    # square shows its own piece of grain.
    plank_l = wood_field(SQ * 4, SQ * 4, rng, 22, *light_pair, fibre_amt=0.14)
    plank_d = wood_field(SQ * 4, SQ * 4, rng, 18, *dark_pair, fibre_amt=0.2)
    img_l, img_d = to_image(plank_l, SQ * 4, SQ * 4), to_image(plank_d, SQ * 4, SQ * 4)
    board = Image.new("RGB", (SIZE, SIZE))
    for row in range(8):
        for col in range(8):
            src = img_l if is_light(col, row) else img_d
            ox, oy = rng.randrange(SQ * 3), rng.randrange(SQ * 3)
            tile = src.crop((ox, oy, ox + SQ, oy + SQ))
            board.paste(tile, (col * SQ, row * SQ))
    # Remove the dark, hairline seams between the tiles without softening the
    # alternating square pattern or the wood grain.
    for edge in range(SQ, SIZE, SQ):
        board.paste(board.crop((0, edge - 4, SIZE, edge - 3)).resize((SIZE, 3), Image.NEAREST), (0, edge - 3))
        board.paste(board.crop((0, edge + 3, SIZE, edge + 4)).resize((SIZE, 3), Image.NEAREST), (0, edge))
        board.paste(board.crop((edge - 4, 0, edge - 3, SIZE)).resize((3, SIZE), Image.NEAREST), (edge - 3, 0))
        board.paste(board.crop((edge + 3, 0, edge + 4, SIZE)).resize((3, SIZE), Image.NEAREST), (edge, 0))
    return board


def inlay_edges(board, strength):
    """Darkens each square's border a touch so squares read as inlaid."""
    px = board.load()
    for y in range(SIZE):
        for x in range(SIZE):
            lx, ly = x % SQ, y % SQ
            d = min(lx, ly, SQ - 1 - lx, SQ - 1 - ly)
            if d < 2:
                f = 1 - strength * (2 - d) / 2
                r, g, b = px[x, y]
                px[x, y] = (int(r * f), int(g * f), int(b * f))
    return board


# ----------------------------------------------------------------- marble

def marble_field(w, h, rng, base, vein, freq, power, sharp, cloud_col):
    turb = turbulence(w, h, rng, ((3, 1.0), (6, 0.5), (12, 0.25), (24, 0.12), (48, 0.06)))
    cloud = smooth_noise(w, h, 6, 6, rng)
    angle = rng.uniform(0.3, 1.2)
    ca, sa = math.cos(angle), math.sin(angle)
    out = []
    for y in range(h):
        for x in range(w):
            i = y * w + x
            u = (x * ca + y * sa) / w
            v = math.sin((u * freq + turb[i] * power) * math.pi)
            line = (1 - abs(v)) ** sharp
            # A second, fainter set of hairline veins.
            v2 = math.sin((u * freq * 2.3 + turb[i] * power * 1.7 + 0.7) * math.pi)
            hair = (1 - abs(v2)) ** (sharp * 3)
            col = lerp(base, cloud_col, cloud[i] * 0.45)
            out.append(lerp(col, vein, clamp01(line * 0.8 + hair * 0.35)))
    return out


def marble_board(seed):
    rng = random.Random(seed)
    big = SQ * 4
    light = to_image(marble_field(big, big, rng, hexrgb("#F2EFE9"), hexrgb("#A8A49C"), 1.6, 2.2, 22,
                                  hexrgb("#DAD6CE")), big, big)
    dark = to_image(marble_field(big, big, rng, hexrgb("#24493F"), hexrgb("#BFD8CB"), 1.4, 2.4, 30,
                                 hexrgb("#13302A")), big, big)
    board = Image.new("RGB", (SIZE, SIZE))
    for row in range(8):
        for col in range(8):
            src = light if is_light(col, row) else dark
            ox, oy = rng.randrange(big - SQ), rng.randrange(big - SQ)
            tile = src.crop((ox, oy, ox + SQ, oy + SQ))
            if rng.random() < 0.5:
                tile = tile.transpose(Image.FLIP_LEFT_RIGHT)
            board.paste(tile, (col * SQ, row * SQ))
    return polish(inlay_edges(board, 0.08))


def polish(board):
    """A faint diagonal sheen across the whole board."""
    px = board.load()
    for y in range(SIZE):
        for x in range(SIZE):
            t = (x + y) / (2 * SIZE)
            k = 1 + 0.05 * math.exp(-((t - 0.3) ** 2) / 0.02)
            r, g, b = px[x, y]
            px[x, y] = (min(255, int(r * k)), min(255, int(g * k)), min(255, int(b * k)))
    return board


# ------------------------------------------------------------- tournament

def tournament_board(seed):
    """Green and buff vinyl with a fine surface grain and a soft sheen."""
    rng = random.Random(seed)
    light, dark = hexrgb("#EFEAD0"), hexrgb("#6B9658")
    grain = smooth_noise(SIZE, SIZE, 400, 400, rng)
    sheen = smooth_noise(SIZE, SIZE, 3, 3, rng)
    out = []
    for y in range(SIZE):
        for x in range(SIZE):
            i = y * SIZE + x
            base = light if is_light(x // SQ, y // SQ) else dark
            k = 1 + (grain[i] - 0.5) * 0.05 + (sheen[i] - 0.5) * 0.06
            out.append(tuple(min(255, c * k) for c in base))
    return to_image(out, SIZE, SIZE)


# ---------------------------------------------------------- midnight glass

def glass_board(seed):
    """Dark frosted glass tiles, lit from the top left, with a thin edge."""
    rng = random.Random(seed)
    light, dark = hexrgb("#3B3577"), hexrgb("#1A1739")
    edge = hexrgb("#8FE9FF")
    frost = smooth_noise(SIZE, SIZE, 256, 256, rng)
    out = []
    for y in range(SIZE):
        for x in range(SIZE):
            i = y * SIZE + x
            col, row = x // SQ, y // SQ
            lx, ly = (x % SQ) / SQ, (y % SQ) / SQ
            base = light if is_light(col, row) else dark
            # Glossy diagonal: brighter towards the top-left of each tile.
            g = 1.18 - 0.3 * (lx + ly) / 2
            # Bevel highlight along the top and left edges.
            if lx < 0.03 or ly < 0.03:
                g += 0.18
            if lx > 0.97 or ly > 0.97:
                g -= 0.12
            c = tuple(min(255, ch * (g + (frost[i] - 0.5) * 0.08)) for ch in base)
            # A whisper of neon on the bevel of the light tiles.
            if is_light(col, row) and (lx < 0.015 or ly < 0.015):
                c = lerp(c, edge, 0.35)
            out.append(c)
    return to_image(out, SIZE, SIZE)


# ---------------------------------------------------------------- frames

def wood_frame(seed):
    rng = random.Random(seed)
    w = h = 512
    field = wood_field(w, h, rng, 20, hexrgb("#6A4128"), hexrgb("#2A170C"), fibre_amt=0.22)
    # Frames run around the board, so horizontal grain reads better.
    return to_image(field, w, h).transpose(Image.ROTATE_90)


def marble_frame(seed):
    rng = random.Random(seed)
    w = h = 512
    return to_image(marble_field(w, h, rng, hexrgb("#1B3A32"), hexrgb("#A9C9B8"), 1.2, 2.2, 30,
                                 hexrgb("#0E2621")), w, h)


# ------------------------------------------------------------------ main

def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(root, "assets", "boards")
    os.makedirs(out, exist_ok=True)
    jobs = {
        "walnut.jpg": lambda: wood_board(
            (hexrgb("#F1D7A9"), hexrgb("#C99A60")),  # maple
            (hexrgb("#8A5A36"), hexrgb("#3E2414")),  # walnut
            seed=11),
        "marble.jpg": lambda: marble_board(seed=23),
        "tournament.jpg": lambda: tournament_board(seed=37),
        "midnight_glass.jpg": lambda: glass_board(seed=41),
        "walnut_frame.jpg": lambda: wood_frame(seed=53),
        "marble_frame.jpg": lambda: marble_frame(seed=67),
    }
    for name, make in jobs.items():
        img = make().filter(ImageFilter.SMOOTH_MORE) if "glass" not in name else make()
        img.save(os.path.join(out, name), quality=95, optimize=True, progressive=True)
        print(f"wrote {name} ({os.path.getsize(os.path.join(out, name)) // 1024} KB)")


if __name__ == "__main__":
    main()
