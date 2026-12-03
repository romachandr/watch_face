"""Exports the digit fonts as BMFont (.fnt text + .png atlas) for Connect IQ.

Digit glyphs come from tools/digit_fonts.py, extra characters are defined here.
Advances (xadvance) are tuned to the layout in source/Layout.mc.

Usage: python3 tools/export_fonts.py   (writes resources/fonts/)
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import digit_fonts as DF  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get("FONT_OUT") or os.path.join(ROOT, "resources", "fonts")


def dots(w, h, rows, size, round_corners):
    """Colon: square dots of size x size at the given rows."""
    px = set()
    for r0 in rows:
        for y in range(r0, r0 + size):
            for x in range(size):
                px.add((x, y))
        if round_corners:
            px -= {(0, r0), (size - 1, r0), (0, r0 + size - 1), (size - 1, r0 + size - 1)}
    return px


# Extra characters: id -> (pixels, width, xoffset, xadvance)
def extras(font):
    w, h, s, m = DF.FONTS[font]
    if font == "XL":
        # 6x6 dots at y=17..22 and 33..38 from the digit top; 5 px gap on the left (digit advance), 4 px on the right
        return {":": (dots(6, h, (17, 33), 6, True), 6, 0, 10)}
    if font == "L":
        return {"-": ({(x, y) for x in range(1, w - 1) for y in range(m, m + s)}, w, 0, w + 3)}
    if font == "M":
        return {
            ":": (dots(2, h, (5, 10), 2, False), 2, 0, 4),                 # 15:27
            "-": ({(x, y) for x in range(4) for y in (5, 6)}, 4, 0, 6),   # -5°
            "°": ({(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)}, 3, 0, 4),
        }
    if font == "XS":
        return {"-": ({(x, 3) for x in range(w)}, w, 0, w + 1)}
    return {}


# Digit advance (xadvance)
ADVANCE = {"XL": 32, "L": 14, "M": 9, "XS": 5}
# Digit 1: glyph width, offset inside the cell, advance
ONE = {"XL": (27, 0, 32), "L": (11, 0, 14), "M": (3, 1, 8), "XS": (4, 0, 5)}  # M: the 1 is centered between its neighbours


def build(font):
    w, h, s, m = DF.FONTS[font]
    glyphs = []  # (char, pixels, width, xoffset, xadvance)
    for d in "0123456789":
        px = DF.glyph(font, d)
        if d == "1":
            gw, xo, adv = ONE[font]
        else:
            gw, xo, adv = w, 0, ADVANCE[font]
        glyphs.append((d, px, gw, xo, adv))
    for ch, (px, gw, xo, adv) in extras(font).items():
        glyphs.append((ch, px, gw, xo, adv))

    pad = 1
    total_w = sum(g[2] + pad for g in glyphs) + pad
    sheet = Image.new("RGBA", (total_w, h + 2 * pad), (0, 0, 0, 0))
    x = pad
    lines = []
    for ch, px, gw, xo, adv in glyphs:
        for (gx, gy) in px:
            if 0 <= gx < gw and 0 <= gy < h:
                sheet.putpixel((x + gx, pad + gy), (255, 255, 255, 255))
        lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=0 xadvance=%d page=0 chnl=15"
                     % (ord(ch), x, pad, gw, h, xo, adv))
        x += gw + pad
    name = font.lower()
    png = "digits_%s.png" % name
    sheet.save(os.path.join(OUT, png))
    fnt = [
        'info face="Digits%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 '
        'padding=0,0,0,0 spacing=1,1 outline=0' % (font, h),
        "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0 alphaChnl=0 redChnl=4 "
        "greenChnl=4 blueChnl=4" % (h, h, sheet.width, sheet.height),
        'page id=0 file="%s"' % png,
        "chars count=%d" % len(glyphs),
    ] + lines
    with open(os.path.join(OUT, "digits_%s.fnt" % name), "w", encoding="utf-8") as f:
        f.write("\n".join(fnt) + "\n")
    return [g[0] for g in glyphs]


def main():
    os.makedirs(OUT, exist_ok=True)
    xml = ['<fonts>']
    for font in DF.FONTS:
        chars = build(font)
        filt = "".join(chars).replace("&", "&amp;").replace('"', "&quot;")
        xml.append('    <font id="Digits%s" filename="digits_%s.fnt" antialias="false" filter="%s"/>'
                   % (font, font.lower(), filt))
        print(font, "".join(chars))
    xml.append('</fonts>')
    with open(os.path.join(OUT, "fonts.xml"), "w", encoding="utf-8") as f:
        f.write("\n".join(xml) + "\n")


if __name__ == "__main__":
    main()
