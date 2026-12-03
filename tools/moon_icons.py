"""Moon icons by lunar day (30 icons, 16x16, 1-bit).

A pixel is lit by area coverage (8x8 subsamples per pixel); the terminator is an ellipse.
The terminator moves evenly by day (not by the cosine), so neighbouring days differ
(e.g. 41% and 51%). If the Moon is lit but the crescent is thinner than a pixel, a 1 px crescent is drawn.

Usage: python3 tools/moon_icons.py docs/moon_days.png
"""
import math
import os
import sys

SYN = 29.530588853
N = 16
R = 8.0          # disc radius (outer edge of the outline)
GAMMA = 1.15     # terminator scale curve (1 = strictly even; 1.15 = most distinct icons)
SS = 8           # subsamples per axis

OUTLINE = """
.....######.....
...###....###...
..##........##..
.##..........##.
.#............#.
##............##
#..............#
#..............#
#..............#
#..............#
##............##
.#............#.
.##..........##.
..##........##..
...###....###...
.....######.....
"""


def outline():
    rows = OUTLINE.strip("\n").split("\n")
    edge = {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}
    inside = set()
    for y, r in enumerate(rows):
        xs = [x for x, c in enumerate(r) if c == "#"]
        for x in range(min(xs) + 1, max(xs)):
            if (x, y) not in edge:
                inside.add((x, y))
    return edge, inside


def phase_of_day(day):
    """day = lunar day 1..30, the middle of the day is used."""
    return min((day - 0.5) / SYN, 0.9999)


def terminator(p):
    """Terminator position as a fraction of the half-width: 1 = new moon, 0 = quarter, -1 = full moon.
    Even by day (linear in phase) rather than by the cosine: the terminator then moves
    about 1 px a day and neighbouring days are distinguishable. GAMMA bends the scale further."""
    lin = 1 - 4 * p if p < 0.5 else 4 * p - 3
    return math.copysign(abs(lin) ** GAMMA, lin)


def lit_fraction(px, py, p):
    c = terminator(p)
    lit = 0
    tot = 0
    for i in range(SS):
        for j in range(SS):
            x = px + (i + 0.5) / SS - N / 2
            y = py + (j + 0.5) / SS - N / 2
            if x * x + y * y > R * R:
                continue
            tot += 1
            w = math.sqrt(R * R - y * y)
            if (p < 0.5 and x > w * c) or (p >= 0.5 and x < -w * c):
                lit += 1
    return lit / tot if tot else 0.0


def moon(day):
    p = phase_of_day(day)
    edge, inside = outline()
    out = set(edge)
    for (x, y) in inside:
        if lit_fraction(x, y, p) >= 0.5:
            out.add((x, y))
    illum = (1 - math.cos(2 * math.pi * p)) / 2
    if illum > 0.005 and not (out - edge):
        # crescent thinner than a pixel: 1 px along the lit edge (right side when waxing)
        for y in range(4, 12):
            xs = sorted(x for (x, yy) in inside if yy == y)
            out.add((xs[-1], y) if p < 0.5 else (xs[0], y))
    return out


def ascii_art(px):
    return "\n" + "\n".join("".join("#" if (x, y) in px else "." for x in range(N)) for y in range(N)) + "\n"


def main(out):
    from PIL import Image, ImageDraw, ImageFont
    icons = [moon(d) for d in range(1, 31)]
    uniq = len({frozenset(i) for i in icons})
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
    cols, sc = 10, 8
    cw, ch = N * sc + 26, N * sc + 50
    img = Image.new("RGB", (cols * cw + 20, 3 * ch + 70), (245, 245, 245))
    d = ImageDraw.Draw(img)
    d.text((10, 8), "Moon by lunar day: %d distinct icons out of 30 (day 1 = new moon)" % uniq, font=fb, fill=(0, 0, 0))
    for i, px in enumerate(icons):
        day = i + 1
        p = phase_of_day(day)
        illum = (1 - math.cos(2 * math.pi * p)) / 2
        x0 = 10 + (i % cols) * cw
        y0 = 40 + (i // cols) * ch
        d.rectangle([x0, y0, x0 + N * sc, y0 + N * sc], fill=(0, 0, 0))
        for x, y in px:
            d.rectangle([x0 + x * sc + 1, y0 + y * sc + 1, x0 + (x + 1) * sc - 1, y0 + (y + 1) * sc - 1], fill=(240, 240, 240))
        d.rectangle([x0 + N * sc + 4, y0, x0 + N * sc + 6 + N, y0 + N + 2], fill=(0, 0, 0))
        for x, y in px:
            d.point((x0 + N * sc + 5 + x, y0 + 1 + y), fill=(240, 240, 240))
        d.text((x0, y0 + N * sc + 4), "day %d · %d%%" % (day, round(illum * 100)), font=f, fill=(0, 0, 0))
    img.save(out)
    print("distinct icons:", uniq)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "moon_days.png")
