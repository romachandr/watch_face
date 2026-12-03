import Toybox.Graphics;
import Toybox.Lang;

// Dashed 15x15 wind arrow, strictly symmetric about its own axis
// (port of tools/wind_arrows_mock.py). Wind strength:
//   0 calm - circle; 1 light - "##...####"; 2 moderate - "####...##";
//   3 strong - solid double line; 4 storm - filled arrow. Thresholds are settings.
module WindArrow {
    const DIRS = [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]];
    const C = 7;
    const HALF = 6;
    const CALM = [[6, 4], [7, 4], [8, 4], [5, 5], [9, 5], [4, 6], [10, 6], [4, 7], [10, 7],
                  [4, 8], [10, 8], [5, 9], [9, 9], [6, 10], [7, 10], [8, 10]];

    // t = thresholds [calm, light, moderate, strong] in m/s (settings)
    function level(ws as Float, t as Array<Float>) as Number {
        for (var i = 0; i < 4; i++) {
            if (ws < t[i]) {
                return i;
            }
        }
        return 4;
    }

    // bearingFrom = direction the wind blows from (meteo, 0 = north). The arrow points downwind.
    // Index 0..7 clockwise from east (as in DIRS).
    function dirIndex(bearingFrom as Number) as Number {
        var to = (bearingFrom + 180) % 360;
        var fromEast = (to - 90 + 360) % 360;
        return ((fromEast + 22) / 45) % 8;
    }

    function abs(v as Number) as Number {
        return v < 0 ? -v : v;
    }

    // light: 2 at the tail, gap 3, then solid; moderate: 4, gap 3, then solid
    function dashOn(lvl as Number, i as Number, len as Number) as Boolean {
        if (lvl == 1) { return i < 2 || i >= 5; }
        if (lvl == 2) { return i < 4 || i >= 7; }
        return true;
    }

    function draw(dc as Dc, x0 as Number, y0 as Number, k as Number, lvl as Number) as Void {
        if (lvl == 0) {
            for (var n = 0; n < CALM.size(); n++) {
                dc.drawPoint(x0 + CALM[n][0], y0 + CALM[n][1]);
            }
            return;
        }
        var d = DIRS[k];
        var hollow = lvl < 4;
        var s1 = DIRS[(k % 2 == 0) ? (k + 2) % 8 : (k + 1) % 8];
        var s2 = DIRS[(k % 2 == 0) ? (k + 6) % 8 : (k + 7) % 8];
        var len = (k % 2 == 0) ? 9 : 10;     // shaft cells before the head
        for (var i = 0; i < len; i++) {
            if (!dashOn(lvl, i, len)) {
                continue;
            }
            var cx = x0 + C + d[0] * (i - HALF);
            var cy = y0 + C + d[1] * (i - HALF);
            dc.drawPoint(cx + s1[0], cy + s1[1]);
            dc.drawPoint(cx + s2[0], cy + s2[1]);
            // storm: filled shaft; on diagonals the tail has no corner pixel (straight cut)
            if (!hollow && !(k % 2 == 1 && i == 0)) {
                dc.drawPoint(cx, cy);
            }
        }
        var tx = x0 + C + d[0] * HALF;
        var ty = y0 + C + d[1] * HALF;
        if (k % 2 == 0) {
            var back = DIRS[(k + 4) % 8];
            var w = DIRS[(k + 2) % 8];
            for (var s = 0; s < 4; s++) {
                for (var t = -s; t <= s; t++) {
                    var edge = abs(t) == s || (s == 3 && abs(t) >= 2);
                    if (edge || !hollow) {
                        dc.drawPoint(tx + back[0] * s + w[0] * t, ty + back[1] * s + w[1] * t);
                    }
                }
            }
        } else {
            var a = DIRS[(k + 3) % 8];
            var b = DIRS[(k + 5) % 8];
            for (var ai = 0; ai <= 5; ai++) {
                for (var bi = 0; bi <= 5 - ai; bi++) {
                    var edge = ai == 0 || bi == 0 || (ai + bi == 5 && abs(ai - bi) >= 2);
                    if (edge || !hollow) {
                        dc.drawPoint(tx + a[0] * ai + b[0] * bi, ty + a[1] * ai + b[1] * bi);
                    }
                }
            }
        }
    }
}
