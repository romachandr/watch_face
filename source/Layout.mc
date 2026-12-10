import Toybox.Lang;

// Element coordinates on the 176x176 screen.
// x, y = top-left corner of a glyph/icon.
module Layout {
    // Time: XL font, digit advance 32, colon at x 69..74
    const TIME_X = 5;
    const TIME_Y = 76;

    // Seconds: L font. Area redrawn every second (onPartialUpdate)
    const SEC_X = 146;
    const SEC_Y = 108;
    const SEC_CLIP_X = 145;
    const SEC_CLIP_Y = 107;
    const SEC_CLIP_W = 30;
    const SEC_CLIP_H = 21;

    // Subscreen per the SDK device profile: x 113..174, y 0..61, center (144, 31).
    // Heart rate: L font, digits at x 130..154, y 22..40
    const HR_CX = 142;
    const HR_Y = 22;
    // heart rate redraw area: up to 3 digits (39 px), centered, inside the subscreen
    const HR_CLIP_X = 120;
    const HR_CLIP_Y = 21;
    const HR_CLIP_W = 44;
    const HR_CLIP_H = 21;

    // Date: system font FONT_XTINY.
    // The font draws capitals about 6 px below the drawing point (measured on the device);
    // to get the cap top at y=52 we draw at y=46.
    const DATE_X = 3;
    const DATE_Y = 46;

    // Progress bars, 2 px thick
    const BAR_X = 3;
    const BAR_H = 2;
    const SUN_BAR_Y = 70;
    const SUN_BAR_MAX = 108;    // up to the start of the second minute digit
    const STEPS_BAR_Y = 132;
    const STEPS_BAR_MAX = 173;  // up to the right edge of the screen

    // Bottom block, M font
    const STEPS_X = 32;
    const STEPS_Y = 139;
    const KCAL_X = 54;
    const KCAL_Y = 160;
    const BATT_X = 124;
    const BATT_Y = 159;

    // Top block, M font
    const TEMP_X = 50;
    const TEMP_Y = 5;
    const SUNTIME_X = 28;
    const SUNTIME_Y = 32;

    // Air quality (y 21..27): "O2" label (shifted right because of the cut screen corner),
    // value at the x of the sunset time, 6-segment scale
    const AQI_LABEL_X = 13;
    const AQI_Y = 21;
    const AQI_LABEL_Y = 22;      // "O2" 1 px below the value
    const AQI_NUM_X = 28;

    // Sun and Moon row
    const SUN_ICON_X = 8;
    const SUN_ICON_Y = 32;       // sunset/sunrise icon
    const MOON_X = 81;
    const MOON_Y = 31;

    // Icons (tools/export_icons.py)
    const ICON_STEPS_X = 14;
    const ICON_STEPS_Y = 138;
    const ICON_KCAL_X = 37;
    const ICON_KCAL_Y = 160;
    const ICON_BT_X = 146;
    const ICON_BT_Y = 77;
    const ICON_NOTIFY_X = 162;
    const ICON_NOTIFY_Y = 77;
    const ICON_ALARM_X = 147;
    const ICON_ALARM_Y = 92;
    // Stealth mode: below the notifications icon, on the alarm row.
    // Blinks (1 s out of 3) while the phone is not connected.
    const ICON_STEALTH_X = 161;
    const ICON_STEALTH_Y = 92;
    const ICON_STEALTH_W = 11;
    const ICON_STEALTH_H = 7;
    // Weather source letter 5x7 (O = Open-Meteo, G = Garmin), centered in the stealth slot
    const ICON_SRC_X = 164;
    const ICON_SRC_Y = 92;

    // Weather: 14x14 icon, temperature in M font, 15x15 wind arrow
    const WX_ICON_X = 33;
    const WX_ICON_Y = 5;
    // the 15x15 arrow shares the vertical axis with the Moon (16x16 at x=81..96)
    const WIND_X = 79;           // 19x19 arrow, centered on the moon axis
    const WIND_Y = 3;

    // Battery 17x11: 15x11 body, 2x5 terminal, 11x7 fill
    const BATT_ICON_X = 105;
    const BATT_ICON_Y = 161;

    // Heart rate histogram 50x20, max/min labels on the left
    const GRAPH_X = 111;
    const GRAPH_Y = 135;
}
