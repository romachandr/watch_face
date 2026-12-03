"""Digit fonts of the watch face (1-bit), generated from a small set of rules.

All four fonts are seven-segment. They differ in size, stroke width and corner treatment
(rules):

  XL  27x52, stroke 7  time          turns rounded with a 3-1-1 step, free ends cut by 1 px,
                                      one rounding pixel in inner corners
  L   11x19, stroke 3  HR, seconds   every convex corner cut by 1 px (rounded stroke ends)
  M    7x13, stroke 2  small numbers only outer corners on turns are cut
  XS   4x7,  stroke 1  graph labels  no corner treatment

Usage: python3 tools/digit_fonts.py docs/digit_fonts.png
The module is also used by tools/export_fonts.py to export BMFont files.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

FONTS = {
    #       w   h  stroke mid_top
    "XL": (27, 52, 7, 22),
    "L":  (11, 19, 3, 8),
    "M":  (7, 13, 2, 5),
    "XS": (4, 7, 1, 3),
}
SEGS = {"0": "abcdef", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd",
        "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}


def seven(font, segs):
    w, h, s, m = FONTS[font]
    px = set()

    def rect(x0, y0, x1, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px.add((x, y))
    if "a" in segs: rect(0, 0, w - 1, s - 1)
    if "d" in segs: rect(0, h - s, w - 1, h - 1)
    if "g" in segs: rect(0, m, w - 1, m + s - 1)
    if "f" in segs: rect(0, 0, s - 1, m + s - 1)
    if "b" in segs: rect(w - s, 0, w - 1, m + s - 1)
    if "e" in segs: rect(0, m, s - 1, h - 1)
    if "c" in segs: rect(w - s, m, w - 1, h - 1)
    # free ends of the middle bar (3) and the top bar (7): nothing is added
    return px


DIAG = [(-1, -1), (1, -1), (-1, 1), (1, 1)]


def convex_corners(px):
    """(x, y, dx, dy): the pixel is a convex corner, empty outside in directions dx, dy."""
    out = []
    for (x, y) in px:
        for dx, dy in DIAG:
            if (x + dx, y) not in px and (x, y + dy) not in px and (x + dx, y + dy) not in px:
                out.append((x, y, dx, dy))
    return out


def run_len(px, x, y, dx, dy):
    n = 0
    while (x + dx * n, y + dy * n) in px:
        n += 1
    return n


def style(font, px):
    w, h, s, m = FONTS[font]
    px = set(px)
    if font == "XS":
        return px
    corners = convex_corners(px)
    if font == "L":
        return px - {(x, y) for x, y, _, _ in corners}
    if font == "M":
        cut = set()
        for x, y, dx, dy in corners:
            # a turn: both a long horizontal and a long vertical run start at the corner
            if run_len(px, x, y, -dx, 0) > s and run_len(px, x, y, 0, -dy) > s:
                cut.add((x, y))
        return px - cut
    # XL
    # turns (horizontal into vertical) are rounded with a 3-1-1 step;
    # free ends of bars and verticals are cut by 1 px - flat, like the "4"
    cut, add = set(), set()
    for x, y, dx, dy in corners:
        turn = run_len(px, x, y, -dx, 0) > s and run_len(px, x, y, 0, -dy) > s
        if turn:
            for k in range(3):
                cut.add((x - dx * k, y))
            cut.add((x, y - dy))
            cut.add((x, y - 2 * dy))
        else:
            cut.add((x, y))
    # inner corners: an empty pixel whose two axis neighbours and diagonal are set
    for x in range(w):
        for y in range(h):
            if (x, y) in px:
                continue
            for dx, dy in DIAG:
                if (x + dx, y) in px and (x, y + dy) in px and (x + dx, y + dy) in px:
                    # only inside the glyph (not outside at the edge)
                    if 0 < x < w - 1 and 0 < y < h - 1:
                        add.add((x, y))
    return (px - cut) | add


def one(font):
    """Each font has its own digit 1."""
    w, h, s, m = FONTS[font]
    px = set()
    if font == "XL":   # vertical in the middle of the cell, rounded ends
        x0 = (w - s) // 2 + 1          # 1 px right of the cell center
        px = {(x, y) for x in range(x0, x0 + s) for y in range(h)}
        px -= {(x0, 0), (x0 + s - 1, 0), (x0, h - 1), (x0 + s - 1, h - 1)}
    elif font == "L":  # full-height right vertical
        px = style("L", {(x, y) for x in range(w - s, w) for y in range(h)})
    elif font == "M":  # narrow: flag at top-left + 2 px stroke (glyph width 3)
        px = {(x, y) for x in (1, 2) for y in range(h)} | {(0, 0), (0, 1)}
    else:              # XS: right vertical and a flag
        px = {(3, y) for y in range(h)} | {(2, 1)}
    return px


def glyph(font, d):
    return one(font) if d == "1" else style(font, seven(font, SEGS[d]))


def glyph_width(font, d):
    return 3 if (font == "M" and d == "1") else FONTS[font][0]


def to_ascii(font, d):
    px = glyph(font, d)
    w, h = glyph_width(font, d), FONTS[font][1]
    return ["".join("#" if (x, y) in px else "." for x in range(w)) for y in range(h)]


def main(out):
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
    scale = {"XL": 4, "L": 7, "M": 9, "XS": 12}
    titles = {"XL": "XL - time (27×52, stroke 7)", "L": "L - heart rate, seconds (11×19, stroke 3)",
              "M": "M - temperature, sun time, steps, calories, battery (7×13, stroke 2)",
              "XS": "XS - graph labels (4×7, stroke 1)"}
    W = 1500
    H = sum(60 + FONTS[fn][1] * scale[fn] + 2 * scale[fn] + 30 for fn in FONTS) + 40
    img = Image.new("RGB", (W, H), (245, 245, 245))
    dr = ImageDraw.Draw(img)
    y0 = 20
    for fn in FONTS:
        sc = scale[fn]
        w, h = FONTS[fn][:2]
        dr.text((20, y0), titles[fn], font=fb, fill=(0, 0, 0))
        y0 += 30
        x = 20
        for d in "0123456789":
            px = glyph(fn, d)
            cw = max(glyph_width(fn, d), w) * sc
            dr.rectangle([x, y0, x + cw + 2 * sc, y0 + h * sc + 2 * sc], fill=(0, 0, 0))
            for (px_, py_) in px:
                dr.rectangle([x + sc + px_ * sc, y0 + sc + py_ * sc,
                              x + sc + (px_ + 1) * sc - 2, y0 + sc + (py_ + 1) * sc - 2], fill=(240, 240, 240))
            x += cw + 2 * sc + 10
        y0 += h * sc + 2 * sc + 40
    img = img.crop((0, 0, W, y0))
    img.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "digit_fonts.png")
