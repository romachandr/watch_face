"""Icon and heart rate histogram sheet (1-bit).

Usage: python3 tools/icons_mock.py docs/icons.png
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def parse(art):
    rows = art.strip("\n").split("\n")
    return {(x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "#"}, len(rows[0]), len(rows)


# --- steps: walking person 12x17 (the launcher icon is the same drawing at 3x) ---
WALKER = """
....###.....
...#####....
...#####....
...#####....
....###.....
............
....##......
...####.....
..#####.....
.##.###.#...
.#..###.##..
.#..###..#..
....####....
....#..##...
...##...##..
.###.....#..
.#.......##.
"""

# --- Bluetooth 7x11 ---
BT = """
...#...
...##..
.#.#.#.
..##..#
...#.#.
...##..
...#.#.
..##..#
.#.#.#.
...##..
...#...
"""


def battery(level):
    """Battery 17x11, symmetric about the horizontal axis.
    15x11 body with rounded corners, centered 2x5 terminal, fill with a 1 px gap."""
    W, H = 15, 11
    px = set()
    for x in range(W):
        px.add((x, 0)); px.add((x, H - 1))
    for y in range(H):
        px.add((0, y)); px.add((W - 1, y))
    px -= {(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)}          # rounded corners
    for x in (W, W + 1):                                              # 2x5 terminal
        for y in range(3, 8):
            px.add((x, y))
    inner_w = W - 4                                                   # 11 fill columns
    n = round(inner_w * level / 100)
    for x in range(2, 2 + n):
        for y in range(2, H - 2):
            px.add((x, y))
    return px, W + 2, H


def hr_graph_sample():
    """Histogram as drawn by HrGraph: axes + solid bars, with smooth sample data."""
    import math
    w, h = 50, 20
    vals = [62 + 10 * math.sin(i / 5.0) + 7 * math.sin(i / 2.3) + (14 if 30 < i < 36 else 0) for i in range(49)]
    lo, hi = min(vals), max(vals)
    px = {(0, y) for y in range(h)} | {(x, h - 1) for x in range(w)}   # axes
    for i, v in enumerate(vals):
        bar = 2 + int((v - lo) * (h - 1 - 2) / (hi - lo))
        for y in range(h - 1 - bar, h - 1):
            px.add((i + 1, y))
    return px, w, h


def draw(dr, px, w, h, x0, y0, sc, col=(240, 240, 240), bg=(0, 0, 0), grid=True):
    dr.rectangle([x0, y0, x0 + w * sc, y0 + h * sc], fill=bg)
    if grid and sc >= 6:
        for g in range(1, w):
            dr.line([x0 + g * sc, y0, x0 + g * sc, y0 + h * sc], fill=(30, 30, 30))
        for g in range(1, h):
            dr.line([x0, y0 + g * sc, x0 + w * sc, y0 + g * sc], fill=(30, 30, 30))
    for x, y in px:
        dr.rectangle([x0 + x * sc + (1 if grid else 0), y0 + y * sc + (1 if grid else 0),
                      x0 + (x + 1) * sc - 1, y0 + (y + 1) * sc - 1], fill=col)


def main(out):
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 16)
    fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 18)
    img = Image.new("RGB", (1100, 920), (245, 245, 245))
    dr = ImageDraw.Draw(img)

    # 1. steps and Bluetooth
    dr.text((20, 10), "Steps and Bluetooth", font=fb, fill=(0, 0, 0))
    items = [("Steps 12×17", parse(WALKER)),
             ("Bluetooth 7×11", parse(BT))]
    x = 20
    for name, (px, w, h) in items:
        dr.text((x, 38), name, font=f, fill=(0, 0, 0))
        draw(dr, px, w, h, x, 62, 14)
        draw(dr, px, w, h, x, 62 + 19 * 14 + 14, 3, grid=False)
        x += max(w * 14, 260) + 40

    # 2. battery
    y = 420
    dr.text((20, y), "Battery 17×11 (symmetric, fill by charge level)", font=fb, fill=(0, 0, 0))
    x = 20
    for lvl in (100, 75, 62, 50, 25, 10, 0):
        px, w, h = battery(lvl)
        dr.text((x, y + 28), "%d%%" % lvl, font=f, fill=(0, 0, 0))
        draw(dr, px, w, h, x, y + 52, 9)
        draw(dr, px, w, h, x, y + 52 + h * 9 + 12, 3, grid=False)
        x += w * 9 + 28

    # 3. histogram
    y = 640
    dr.text((20, y), "Heart rate histogram 50×20 (axes + solid bars, sample data)", font=fb, fill=(0, 0, 0))
    draw(dr, *hr_graph_sample(), 20, y + 34, 12)
    img.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "icons.png")
