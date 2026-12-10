"""Renders the dashed wind arrow sheet (1-bit) as an enlarged PNG.

The arrow is strictly symmetric about its own axis:
- "thin" shaft = two 1 px edge lines with an empty middle line (3 px wide);
- "thick" shaft (storm) = a filled 3 px band;
- wind strength = dash pattern (the same on both lines), see dash().

The logic is the same as in source/WindArrow.mc.
Usage: python3 tools/wind_arrows_mock.py docs/wind_arrows.png
"""
import sys
from PIL import Image, ImageDraw, ImageFont

HALF = 8             # grid steps from the center to the tip
SIZE = 2 * HALF + 3  # arrow area, screen px (odd, so the axis passes through the center)
C = HALF + 1         # center
N_AXIS = 5           # head rows of a straight arrow (base 2*N_AXIS-1 wide)
N_DIAG = 6           # head leg length of a diagonal arrow
SCALE = 10           # preview scale

# 8 directions clockwise in screen coordinates (y down)
DIRS = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
DIR_CH = "→↘↓↙←↖↑↗"

LEVELS = ["Calm\n< 1.5", "Light\n1.5 – 5.0", "Moderate\n5.0 – 10.0",
          "Strong\n10.0 – 15.0", "Storm\n≥ 15.0"]

def dash(level, length, diagonal=False):
    """Shaft dash pattern from tail to head (1 = lit), length = number of shaft cells.
    Light:    2 at the tail, gap 3, then solid up to the head.
    Moderate: 4 at the tail, gap 3, then solid up to the head.
    Strong and storm: solid."""
    if level == 1:
        return [1, 1, 0, 0, 0] + [1] * (length - 5)
    if level == 2:
        return [1, 1, 1, 1, 0, 0, 0] + [1] * (length - 7)
    return [1] * length
HOLLOW = {1: True, 2: True, 3: True, 4: False}


def v(k):
    return DIRS[k % 8]


def side_offsets(k):
    """Two offsets to opposite sides of the axis, one line apart.
    Straight direction: the perpendicular. Diagonal: the two neighbouring axis
    directions (for ↘ these are → and ↓), mirrored about the arrow axis."""
    return (v(k + 2), v(k + 6)) if k % 2 == 0 else (v(k + 1), v(k + 7))


# calm: a 9x9 circle around the center (offsets from C)
CALM = [(-1, -4), (0, -4), (1, -4), (-2, -3), (2, -3), (-3, -2), (3, -2),
        (-4, -1), (4, -1), (-4, 0), (4, 0), (-4, 1), (4, 1),
        (-3, 2), (3, 2), (-2, 3), (2, 3), (-1, 4), (0, 4), (1, 4)]


def calm():
    return {(C + x, C + y) for x, y in CALM}


def head_cells(k, tip):
    """Head cells: (point, on_outline)."""
    out = []
    if k % 2 == 0:
        # triangle: row s back from the tip is 2s+1 wide, the last row is the base
        back, (wx, wy) = v(k + 4), v(k + 2)
        n = N_AXIS
        for s in range(n):
            cx, cy = tip[0] + back[0] * s, tip[1] + back[1] * s
            for t in range(-s, s + 1):
                edge = abs(t) == s or (s == n - 1 and abs(t) >= 2)
                out.append(((cx + wx * t, cy + wy * t), edge))
    else:
        # diagonal: wings along the axes, a+b <= n
        (ax, ay), (bx, by) = v(k + 3), v(k + 5)
        n = N_DIAG
        for a in range(n + 1):
            for b in range(n + 1 - a):
                edge = a == 0 or b == 0 or (a + b == n and abs(a - b) >= 2)
                out.append(((tip[0] + ax * a + bx * b, tip[1] + ay * a + by * b), edge))
    return out


def arrow(level, k):
    if level == 0:
        return calm()
    px = set()
    dx, dy = v(k)
    tip = (C + dx * HALF, C + dy * HALF)
    hollow = HOLLOW[level]
    s1, s2 = side_offsets(k)
    head = head_cells(k, tip)
    head_set = {p for p, _ in head}
    n = 2 * HALF + 1
    length = next(i for i in range(n)
                  if (C + dx * (i - HALF), C + dy * (i - HALF)) in head_set)
    pat = dash(level, length, k % 2 == 1)
    for i in range(length):
        x, y = C + dx * (i - HALF), C + dy * (i - HALF)
        if not pat[i]:
            continue
        for ox, oy in (s1, s2):
            px.add((x + ox, y + oy))
        # storm: filled shaft; on diagonals the corner pixel of the tail is removed
        # so the end is a straight cut across the arrow
        if not hollow and not (k % 2 == 1 and i == 0):
            px.add((x, y))
    for p, edge in head:
        if edge or not hollow:
            px.add(p)
    return {(x, y) for x, y in px if 0 <= x < SIZE and 0 <= y < SIZE}


def draw_cell(d, x0, y0, pixels, scale, grid=True):
    cell = SIZE * scale
    d.rectangle([x0, y0, x0 + cell, y0 + cell], fill=(0, 0, 0))
    if grid:
        for g in range(1, SIZE):
            col = (70, 30, 30) if g in (C, C + 1) else (30, 30, 30)
            d.line([x0 + g * scale, y0, x0 + g * scale, y0 + cell], fill=col)
            d.line([x0, y0 + g * scale, x0 + cell, y0 + g * scale], fill=col)
    pad = 1 if grid else 0
    for (px, py) in pixels:
        d.rectangle([x0 + px * scale + pad, y0 + py * scale + pad,
                     x0 + (px + 1) * scale - 1 - pad + (1 - pad),
                     y0 + (py + 1) * scale - 1 - pad + (1 - pad)], fill=(255, 255, 255))


def check_symmetry(level, k):
    """Mirroring about the arrow axis must give the same image."""
    p = arrow(level, k)
    if k % 2 == 0:
        m = (lambda x, y: (x, 2 * C - y)) if k in (0, 4) else (lambda x, y: (2 * C - x, y))
    else:
        m = (lambda x, y: (y, x)) if k in (1, 5) else (lambda x, y: (2 * C - y, 2 * C - x))
    return {m(x, y) for x, y in p} == p


def main(out):
    assert all(check_symmetry(l, k) for l in range(5) for k in range(8)), "asymmetry"
    cell = SIZE * SCALE
    gap, left, top = 16, 70, 64
    real = 3
    W = left + len(LEVELS) * (cell + gap) + 40 + len(LEVELS) * (SIZE * real + 8)
    H = top + 8 * (cell + gap) + 10
    img = Image.new("RGB", (W, H), (245, 245, 245))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
    fb = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
    for j, name in enumerate(LEVELS):
        d.multiline_text((left + j * (cell + gap), 8), name + " m/s", font=f, fill=(0, 0, 0))
    rx = left + len(LEVELS) * (cell + gap) + 40
    d.multiline_text((rx, 8), "Scale 3x\n(close to real size)", font=f, fill=(0, 0, 0))
    for k in range(8):
        y0 = top + k * (cell + gap)
        d.text((18, y0 + cell // 2 - 16), DIR_CH[k], font=fb, fill=(0, 0, 0))
        for j in range(len(LEVELS)):
            draw_cell(d, left + j * (cell + gap), y0, arrow(j, k), SCALE)
            draw_cell(d, rx + j * (SIZE * real + 8), y0 + (cell - SIZE * real) // 2,
                      arrow(j, k), real, grid=False)
    img.save(out)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "wind_arrows.png")
