#!/usr/bin/env python3
"""Generates Android, iOS and web launcher icons.

Input: a square image used as the app's icon artwork. Requires Pillow.

Usage:
  python3 tool/generate_launcher_icons.py \
      [--source assets/logos/logo.jpeg] [--background "#2B160C"]

The source art is reused for app stores, Android adaptive icons and web icons.
"""
import argparse
import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "android", "app", "src", "main", "res")

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
LEGACY_DP = 48
ADAPTIVE_DP = 108


def hex_to_rgba(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def composite(fg, bg_rgba):
    canvas = Image.new("RGBA", fg.size, bg_rgba)
    canvas.alpha_composite(fg)
    return canvas


def rounded(img, radius_ratio=0.18):
    mask = Image.new("L", img.size, 0)
    r = int(img.size[0] * radius_ratio)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.size[0] - 1, img.size[1] - 1), r, fill=255)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    return out


def write(img, path, size):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(path, optimize=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", default=os.path.join(ROOT, "assets", "logos", "logo.jpeg"))
    parser.add_argument("--background", default="#2B160C")
    args = parser.parse_args()

    fg = Image.open(args.source).convert("RGBA")
    bg = hex_to_rgba(args.background)
    full = composite(fg, bg)
    legacy = rounded(full)

    for name, scale in DENSITIES.items():
        folder = os.path.join(RES, f"mipmap-{name}")
        write(legacy, os.path.join(folder, "ic_launcher.png"), round(LEGACY_DP * scale))
        write(fg, os.path.join(folder, "ic_launcher_foreground.png"), round(ADAPTIVE_DP * scale))

    # iOS app icon catalog.
    icon_set = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
    catalog = json.load(open(os.path.join(icon_set, "Contents.json"), encoding="utf-8"))
    for entry in catalog["images"]:
        pixels = round(float(entry["size"].split("x")[0]) * float(entry["scale"].rstrip("x")))
        write(full, os.path.join(icon_set, entry["filename"]), pixels)

    anydpi = os.path.join(RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi, exist_ok=True)
    with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background"/>\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
            '</adaptive-icon>\n'
        )
    with open(os.path.join(RES, "values", "ic_launcher_background.xml"), "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
            f'    <color name="ic_launcher_background">{args.background}</color>\n'
            '</resources>\n'
        )

    # Web build (used only for development testing in Chrome).
    web = os.path.join(ROOT, "web")
    write(legacy, os.path.join(web, "favicon.png"), 32)
    write(legacy, os.path.join(web, "icons", "Icon-192.png"), 192)
    write(legacy, os.path.join(web, "icons", "Icon-512.png"), 512)
    write(full, os.path.join(web, "icons", "Icon-maskable-192.png"), 192)
    write(full, os.path.join(web, "icons", "Icon-maskable-512.png"), 512)

    print("Launcher icons written.")


if __name__ == "__main__":
    main()
