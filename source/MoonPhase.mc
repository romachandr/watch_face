import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// Lunar day from the mean synodic month, counted from the new moon of 2000-01-06 18:14 UTC.
// Moon icons for days 0..29 (tools/moon_icons.py); only the current one is kept in memory.
module MoonPhase {
    const SYNODIC = 29.530588853d;
    const NEW_MOON_JD = 2451550.26d;

    const IDS = [
        Rez.Drawables.Moon0, Rez.Drawables.Moon1, Rez.Drawables.Moon2, Rez.Drawables.Moon3,
        Rez.Drawables.Moon4, Rez.Drawables.Moon5, Rez.Drawables.Moon6, Rez.Drawables.Moon7,
        Rez.Drawables.Moon8, Rez.Drawables.Moon9, Rez.Drawables.Moon10, Rez.Drawables.Moon11,
        Rez.Drawables.Moon12, Rez.Drawables.Moon13, Rez.Drawables.Moon14, Rez.Drawables.Moon15,
        Rez.Drawables.Moon16, Rez.Drawables.Moon17, Rez.Drawables.Moon18, Rez.Drawables.Moon19,
        Rez.Drawables.Moon20, Rez.Drawables.Moon21, Rez.Drawables.Moon22, Rez.Drawables.Moon23,
        Rez.Drawables.Moon24, Rez.Drawables.Moon25, Rez.Drawables.Moon26, Rez.Drawables.Moon27,
        Rez.Drawables.Moon28, Rez.Drawables.Moon29
    ];

    // Lunar day 0..29 (0 = new moon, ~14-15 = full moon)
    function day(unix as Number, southern as Boolean) as Number {
        var jd = unix.toDouble() / 86400.0d + 2440587.5d;
        var age = jd - NEW_MOON_JD;
        age = age - SYNODIC * Math.floor(age / SYNODIC);
        var d = age.toNumber();
        if (d > 29) { d = 29; }
        // mirrored in the southern hemisphere: day d looks like day 29 - d
        return southern ? 29 - d : d;
    }

    function resourceId(d as Number) as ResourceId {
        return IDS[d] as ResourceId;
    }
}
