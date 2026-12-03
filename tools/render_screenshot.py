"""Renders a screenshot of the watch face from the real project resources.

Uses the BMFont files in resources/fonts, the icons in resources/drawables, the coordinates
in source/Layout.mc and the same wind arrow model as source/WindArrow.mc, with sample data.
The date uses the device system font on the watch; here it is approximated with DejaVu Sans Bold.

Usage: python3 tools/render_screenshot.py docs/screenshot.png
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmfont as P               # noqa: E402  (BMFont loader, drawText, Layout.mc parser)
import wind_arrows_mock as W     # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DRAW = os.path.join(ROOT, "resources", "drawables")
N = 176

# sample data
SAMPLE = {
    "time": "10:08", "sec": 42, "hr": 64, "date": "Tue 01 Dec",
    "wx_icon": "wx_partlyday.png", "temp": "-2°",
    "wind_to": 7, "wind_level": 2,                 # NE, moderate
    "aqi": 42, "aqi_level": 1,                     # US AQI, good
    "sun_icon": "icon_sunset.png", "sun_text": "5:19", "sun_progress": 0.35,
    "moon_day": 22,
    "steps": 3145, "step_goal": 5000, "kcal": 1477, "battery": 63,
}


def icon(px, name, x, y):
    img = Image.open(os.path.join(DRAW, name)).convert("RGBA")
    for j in range(img.height):
        for i in range(img.width):
            if img.getpixel((i, j))[3] > 0:
                px.add((x + i, y + j))


def rect(px, x, y, w, h):
    for j in range(y, y + h):
        for i in range(x, x + w):
            px.add((i, j))


def bold_text(x, cap_top, text, size=17):
    """1-bit bold text, horizontally condensed to resemble the device font."""
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", size)
    img = Image.new("L", (300, 40), 0)
    ImageDraw.Draw(img).text((0, 0), text, font=font, fill=255)
    img = img.crop(img.getbbox())
    img = img.resize((int(img.width * 0.78), 13), Image.LANCZOS)
    out = set()
    for j in range(img.height):
        for i in range(img.width):
            if img.getpixel((i, j)) > 110:
                out.add((x + i, cap_top + j))
    return out


def hr_series():
    """Smooth sample heart rate history for 49 bars."""
    return [int(62 + 10 * math.sin(i / 5.0) + 7 * math.sin(i / 2.3) + (14 if 30 < i < 36 else 0))
            for i in range(49)]


def render():
    L = P.layout()
    f = {n: P.load_font(n) for n in ("xl", "l", "m", "xs")}
    s = SAMPLE
    px = set()

    # time, seconds, heart rate
    P.draw_text(px, f["xl"], L["TIME_X"], L["TIME_Y"], s["time"])
    P.draw_text(px, f["l"], L["SEC_X"], L["SEC_Y"], "%02d" % s["sec"])
    hr = str(s["hr"])
    P.draw_text(px, f["l"], L["HR_CX"] - (P.text_width(f["l"], hr) - 3) // 2, L["HR_Y"], hr)

    # date (system font on the device): approximated with DejaVu Sans Bold, cap top at y=52
    px |= bold_text(L["DATE_X"], 52, s["date"])

    # weather row
    icon(px, s["wx_icon"], L["WX_ICON_X"], L["WX_ICON_Y"])
    P.draw_text(px, f["m"], L["TEMP_X"], L["TEMP_Y"], s["temp"])
    for (x, y) in W.arrow(s["wind_level"], s["wind_to"]):
        px.add((L["WIND_X"] + x, L["WIND_Y"] + y))

    # air quality row
    icon(px, "icon_o2.png", L["AQI_LABEL_X"], L["AQI_LABEL_Y"])
    aqi = str(s["aqi"])
    P.draw_text(px, f["xs"], L["AQI_NUM_X"], L["AQI_Y"], aqi)
    x = L["AQI_NUM_X"] + P.text_width(f["xs"], aqi) + 3
    for i in range(6):
        if i < s["aqi_level"]:
            rect(px, x + i * 4, L["AQI_Y"] + 2, 3, 5)
        else:
            px.add((x + i * 4 + 1, L["AQI_Y"] + 4))

    # sun row, moon, daylight bar
    icon(px, s["sun_icon"], L["SUN_ICON_X"], L["SUN_ICON_Y"])
    P.draw_text(px, f["m"], L["SUNTIME_X"], L["SUNTIME_Y"], s["sun_text"])
    icon(px, "moon_%02d.png" % s["moon_day"], L["MOON_X"], L["MOON_Y"])
    rect(px, L["BAR_X"], L["SUN_BAR_Y"], round(L["SUN_BAR_MAX"] * s["sun_progress"]), L["BAR_H"])

    # status icons
    icon(px, "icon_bluetooth.png", L["ICON_BT_X"], L["ICON_BT_Y"])
    icon(px, "icon_notify.png", L["ICON_NOTIFY_X"], L["ICON_NOTIFY_Y"])
    icon(px, "icon_alarm.png", L["ICON_ALARM_X"], L["ICON_ALARM_Y"])
    icon(px, "icon_src_o.png", L["ICON_SRC_X"], L["ICON_SRC_Y"])

    # steps, calories, steps bar
    icon(px, "icon_steps.png", L["ICON_STEPS_X"], L["ICON_STEPS_Y"])
    P.draw_text(px, f["m"], L["STEPS_X"], L["STEPS_Y"], str(s["steps"]))
    icon(px, "icon_kcal.png", L["ICON_KCAL_X"], L["ICON_KCAL_Y"])
    P.draw_text(px, f["m"], L["KCAL_X"], L["KCAL_Y"], str(s["kcal"]))
    rect(px, L["BAR_X"], L["STEPS_BAR_Y"], round(L["STEPS_BAR_MAX"] * min(1, s["steps"] / s["step_goal"])), L["BAR_H"])

    # battery (as in WatchFaceView.drawBattery)
    bx, by = L["BATT_ICON_X"], L["BATT_ICON_Y"]
    rect(px, bx + 1, by, 13, 1)
    rect(px, bx + 1, by + 10, 13, 1)
    rect(px, bx, by + 1, 1, 9)
    rect(px, bx + 14, by + 1, 1, 9)
    rect(px, bx + 15, by + 3, 2, 5)
    rect(px, bx + 2, by + 2, round(11 * s["battery"] / 100), 7)
    P.draw_text(px, f["m"], L["BATT_X"], L["BATT_Y"], str(s["battery"]))

    # heart rate histogram (as in HrGraph.draw)
    gx, gy, H = L["GRAPH_X"], L["GRAPH_Y"], 20
    rect(px, gx, gy, 1, H)
    rect(px, gx, gy + H - 1, 50, 1)
    bars = hr_series()
    lo, hi = min(bars), max(bars)
    for i, v in enumerate(bars):
        h = 2 + (v - lo) * (H - 1 - 2) // (hi - lo)
        rect(px, gx + 1 + i, gy + H - 1 - h, 1, h)
    for text, y in ((str(hi), gy), (str(lo), gy + 12)):
        P.draw_text(px, f["xs"], gx - 3 - P.text_width(f["xs"], text), y, text)
    return {(x, y) for (x, y) in px if 0 <= x < N and 0 <= y < N}


def save(px, out, scale=3):
    img = Image.new("RGB", (N * scale, N * scale), (0, 0, 0))
    for (x, y) in px:
        for j in range(scale):
            for i in range(scale):
                img.putpixel((x * scale + i, y * scale + j), (232, 232, 224))
    img.save(out)
    one = Image.new("1", (N, N), 0)
    for (x, y) in px:
        one.putpixel((x, y), 1)
    one.save(out.replace(".png", "_1x.png"))


if __name__ == "__main__":
    save(render(), sys.argv[1] if len(sys.argv) > 1 else "screenshot.png")
