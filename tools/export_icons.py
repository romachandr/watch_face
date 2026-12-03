"""Exports the icons (1-bit, white on transparent) to resources/drawables/.

Steps and Bluetooth come from tools/icons_mock.py, moon icons from tools/moon_icons.py.
The battery is drawn in code (its fill depends on the charge) and is not exported.

Usage: python3 tools/export_icons.py
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import icons_mock as M  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get("ICON_OUT") or os.path.join(ROOT, "resources", "drawables")

NOTIF = """
.#######.
#.......#
#.......#
#.......#
#.......#
#.......#
.##..###.
..#.#....
..##.....
..#......
"""

ALARM = """
...##...
..####..
..#..#..
..#..#..
.##..##.
.#....#.
##....##
########
...##...
"""

FLAME = """
.....#.....
.....#.....
.....##....
.....##....
....###....
....###....
..#####.#..
.#####..##.
.#####..##.
###.##..###
##..##.####
##..#######
##...######
###....###.
.###...##..
..##...##..
"""

# Sunset: upper half of the sun outlined, lower half filled (the sun goes below the horizon)
SUNSET = """
.......#.......
.......#.......
..#...###...#..
...#########...
...##.....##...
...#.......#...
..##.......##..
###.........###
..###########..
...#########...
...#########...
...#########...
..#...###...#..
.......#.......
.......#.......
"""


def flip_v(art):
    rows = art.strip("\n").split("\n")
    return "\n" + "\n".join(reversed(rows)) + "\n"


# Sunrise: the same icon flipped vertically (upper half filled - the sun has risen)
SUNRISE = flip_v(SUNSET)


# Stealth mode: a wing-shaped triangle with a center line and a notch at the bottom
STEALTH = """
.....#.....
....#.#....
...#.#.#...
..#..#..#..
.#.......#.
#.###.###.#
##...#...##
"""

# --- weather icons 14x14 ---
WX_SUN = """
......##......
.##...##...##.
.###......###.
..#..####..#..
....######....
...###..###...
##.##....##.##
##.##....##.##
...###..###...
....######....
..#..####..#..
.###......###.
.##...##...##.
......##......
"""

WX_MOON = """
....#####.....
..####........
.###..........
.##...........
###...........
##............
##............
##............
##............
###...........
.##.........#.
.####.....###.
..##########..
....######....
"""

CLOUD = """
......####....
.....#....#...
..###......##.
.#...........#
#............#
#............#
.############.
"""

SMALL_SUN = """
....#....
.#.....#.
...###...
..#####..
#.#####.#
..#####..
...###...
.#.....#.
....#....
"""

SMALL_MOON = """
..####...
.##......
##.......
##.......
##.......
##.......
.##....#.
..#####..
"""


def _grid(art):
    px, w, h = M.parse(art)
    return px, w, h


def compose(parts, w=14, h=14):
    """parts: list of (art, dx, dy, occlude). occlude: first erase the area inside the shape."""
    out = set()
    for art, dx, dy, occ in parts:
        px, pw, ph = _grid(art)
        if occ:
            rows = art.strip("\n").split("\n")
            for y, r in enumerate(rows):
                xs = [x for x, c in enumerate(r) if c == "#"]
                if xs:
                    for x in range(min(xs), max(xs) + 1):
                        out.discard((x + dx, y + dy))
        for x, y in px:
            if 0 <= x + dx < w and 0 <= y + dy < h:
                out.add((x + dx, y + dy))
    return "\n" + "\n".join("".join("#" if (x, y) in out else "." for x in range(w)) for y in range(h)) + "\n"


RAIN_DROPS = """
..#...#...#...
.#...#...#....
..............
...#...#...#..
..#...#...#...
"""

SNOW_FLAKES = """
..#....#....#.
.###..###..###
..#....#....#.
....#....#....
...###..###...
....#....#....
"""

BOLT = """
......##......
.....##.......
....######....
......##......
.....##.......
....#.........
"""

WX_FOG = """
..............
..............
.##########...
..............
...##########.
..............
.##########...
..............
...##########.
..............
.##########...
..............
..............
..............
"""

WEATHER = {
    "WxClearDay": WX_SUN,
    "WxClearNight": WX_MOON,
    "WxPartlyDay": compose([(SMALL_SUN, 0, 0, False), (CLOUD, 0, 7, True)]),
    "WxPartlyNight": compose([(SMALL_MOON, 1, 0, False), (CLOUD, 0, 7, True)]),
    "WxCloudy": compose([(CLOUD, 0, 4, False)]),
    "WxRain": compose([(CLOUD, 0, 0, False), (RAIN_DROPS, 0, 8, False)]),
    "WxSnow": compose([(CLOUD, 0, 0, False), (SNOW_FLAKES, 0, 8, False)]),
    "WxThunder": compose([(CLOUD, 0, 0, False), (BOLT, 0, 7, False)]),
    "WxFog": WX_FOG,
}

# Weather source (in the stealth slot): O = Open-Meteo, G = Garmin weather
SRC_O = """
.###.
#...#
#...#
#...#
#...#
#...#
.###.
"""

SRC_G = """
.###.
#...#
#....
#.###
#...#
#...#
.###.
"""

# Air quality row label: O with a subscript 2
O2 = """
.###.....
#...#....
#...#....
#...#.##.
#...#...#
#...#..#.
.###..###
"""

ICONS = {
    "IconO2": ("icon_o2.png", O2),
    "IconStealth": ("icon_stealth.png", STEALTH),
    "IconSrcO": ("icon_src_o.png", SRC_O),
    "IconSrcG": ("icon_src_g.png", SRC_G),
    "IconSunset": ("icon_sunset.png", SUNSET),
    "IconSunrise": ("icon_sunrise.png", SUNRISE),
    "IconSteps": ("icon_steps.png", M.WALKER),
    "IconBluetooth": ("icon_bluetooth.png", M.BT),
    "IconNotify": ("icon_notify.png", NOTIF),
    "IconAlarm": ("icon_alarm.png", ALARM),
    "IconKcal": ("icon_kcal.png", FLAME),
}
for _id, _art in WEATHER.items():
    ICONS[_id] = ("wx_%s.png" % _id[2:].lower(), _art)
# Moon by lunar day: 30 icons (tools/moon_icons.py)
import moon_icons as _MI  # noqa: E402
for _d in range(1, 31):
    ICONS["Moon%d" % (_d - 1)] = ("moon_%02d.png" % (_d - 1), _MI.ascii_art(_MI.moon(_d)))


def main():
    for rid, (fname, art) in ICONS.items():
        px, w, h = M.parse(art)
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        for x, y in px:
            img.putpixel((x, y), (255, 255, 255, 255))
        img.save(os.path.join(OUT, fname))
        print(rid, fname, "%dx%d" % (w, h))


if __name__ == "__main__":
    main()
