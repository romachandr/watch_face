"""BMFont helpers: load the digit fonts from resources/fonts, emulate Dc.drawText, parse Layout.mc."""
import os
import re
import sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "resources", "fonts")


def load_font(name):
    chars = {}
    for line in open(os.path.join(FONTS, "digits_%s.fnt" % name), encoding="utf-8"):
        if line.startswith("char "):
            d = dict((k, int(v)) for k, v in re.findall(r"(\w+)=(-?\d+)", line))
            chars[chr(d["id"])] = d
    return chars, Image.open(os.path.join(FONTS, "digits_%s.png" % name)).convert("RGBA")


def layout():
    src = open(os.path.join(ROOT, "source", "Layout.mc"), encoding="utf-8").read()
    return dict((k, int(v)) for k, v in re.findall(r"const (\w+) = (-?\d+);", src))


def draw_text(px, font, x, y, text):
    chars, img = font
    for ch in text:
        c = chars[ch]
        for gy in range(c["height"]):
            for gx in range(c["width"]):
                if img.getpixel((c["x"] + gx, c["y"] + gy))[3] > 0:
                    px.add((x + c["xoffset"] + gx, y + c["yoffset"] + gy))
        x += c["xadvance"]


def text_width(font, text):
    return sum(font[0][ch]["xadvance"] for ch in text)
