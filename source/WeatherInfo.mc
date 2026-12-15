import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Weather;

// Current weather for the watch face.
class WxData {
    var temp as Float?;          // °C
    var icon as Symbol = :WxCloudy;
    var windSpeed as Float?;     // m/s
    var windFrom as Number?;     // direction the wind blows from, degrees
    var source as Symbol = :garmin;  // :openmeteo or :garmin

    function initialize() {
    }
}

// Sources: 1) Open-Meteo from the background task (Storage "wx", at most 2 hours old,
//    requested for the current position);
// 2) built-in Garmin weather (via the phone).
module WeatherInfo {
    const MAX_AGE = 2 * 3600;

    function current(isDay as Boolean) as WxData? {
        var wx = Application.Storage.getValue("wx");
        if (wx instanceof Dictionary) {
            var ts = wx["ts"];
            // only data requested for the current position (otherwise a new request is already scheduled)
            if (ts instanceof Number && Time.now().value() - ts < MAX_AGE && LocationStore.matches(wx)) {
                var r = new WxData();
                r.temp = num(wx["t"]);
                r.windSpeed = num(wx["ws"]);
                var wd = num(wx["wd"]);
                r.windFrom = (wd != null) ? wd.toNumber() : null;
                var code = num(wx["c"]);
                var day = num(wx["d"]);
                r.icon = fromWmo((code != null) ? code.toNumber() : 3, (day != null) ? day > 0.5 : isDay);
                r.source = :openmeteo;
                return r;
            }
        }
        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null) {
                var r = new WxData();
                r.temp = (cc.temperature != null) ? (cc.temperature as Numeric).toFloat() : null;
                r.windSpeed = (cc.windSpeed != null) ? (cc.windSpeed as Numeric).toFloat() : null;
                r.windFrom = (cc.windBearing != null) ? (cc.windBearing as Numeric).toNumber() : null;
                r.icon = fromGarmin(cc.condition, isDay);
                return r;
            }
        }
        return null;
    }

    // Air quality index from the background task (at most MAX_AGE old); us: US AQI or European AQI
    function airQuality(us as Boolean) as Number? {
        var wx = Application.Storage.getValue("wx");
        if (!(wx instanceof Dictionary)) {
            return null;
        }
        var ts = wx["aqTs"];
        if (!(ts instanceof Number) || Time.now().value() - ts >= MAX_AGE) {
            return null;
        }
        var v = num(wx[us ? "aqUS" : "aqEU"]);
        return (v != null) ? Math.round(v).toNumber() : null;
    }

    // Air quality row diagnostics: error code of the last request, "--" if the response
    // had no index value or no measurements, null if there was no air quality request yet
    function airDiag() as String? {
        var wx = Application.Storage.getValue("wx");
        if (!(wx instanceof Dictionary)) {
            return null;
        }
        var err = wx["aqErr"];
        // 2: the source answered, but without measurements
        if (err instanceof Number && err != 0 && err != 2) {
            return err.format("%d");
        }
        if (err instanceof Number) {
            return "--";
        }
        return null;
    }

    // Level 1..6 by category: US (EPA) 50/100/150/200/300, European 20/40/60/80/100
    function airLevel(aqi as Number, us as Boolean) as Number {
        var b = us ? [50, 100, 150, 200, 300] : [20, 40, 60, 80, 100];
        var lvl = 1;
        for (var i = 0; i < 5; i++) {
            if (us ? aqi > b[i] : aqi >= b[i]) {
                lvl++;
            }
        }
        return lvl;
    }

    function num(v) as Float? {
        if (v instanceof Number || v instanceof Float || v instanceof Double || v instanceof Long) {
            return (v as Numeric).toFloat();
        }
        return null;
    }

    // WMO weather codes (Open-Meteo)
    function fromWmo(c as Number, isDay as Boolean) as Symbol {
        if (c == 0) { return isDay ? :WxClearDay : :WxClearNight; }
        if (c == 1 || c == 2) { return isDay ? :WxPartlyDay : :WxPartlyNight; }
        if (c == 3) { return :WxCloudy; }
        if (c == 45 || c == 48) { return :WxFog; }
        if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) { return :WxRain; }
        if ((c >= 71 && c <= 77) || c == 85 || c == 86) { return :WxSnow; }
        if (c >= 95) { return :WxThunder; }
        return :WxCloudy;
    }

    // Built-in Garmin weather conditions (Weather.CONDITION_*)
    function fromGarmin(c as Number?, isDay as Boolean) as Symbol {
        if (c == null) { return :WxCloudy; }
        switch (c) {
            case Weather.CONDITION_CLEAR:
            case Weather.CONDITION_MOSTLY_CLEAR:
            case Weather.CONDITION_FAIR:
                return isDay ? :WxClearDay : :WxClearNight;
            case Weather.CONDITION_PARTLY_CLOUDY:
            case Weather.CONDITION_PARTLY_CLEAR:
            case Weather.CONDITION_THIN_CLOUDS:
                return isDay ? :WxPartlyDay : :WxPartlyNight;
            case Weather.CONDITION_FOG:
            case Weather.CONDITION_HAZY:
            case Weather.CONDITION_MIST:
            case Weather.CONDITION_HAZE:
            case Weather.CONDITION_SMOKE:
            case Weather.CONDITION_DUST:
            case Weather.CONDITION_SAND:
            case Weather.CONDITION_SANDSTORM:
            case Weather.CONDITION_VOLCANIC_ASH:
                return :WxFog;
            case Weather.CONDITION_THUNDERSTORMS:
            case Weather.CONDITION_SCATTERED_THUNDERSTORMS:
            case Weather.CONDITION_CHANCE_OF_THUNDERSTORMS:
            case Weather.CONDITION_TORNADO:
            case Weather.CONDITION_HURRICANE:
            case Weather.CONDITION_TROPICAL_STORM:
                return :WxThunder;
            case Weather.CONDITION_SNOW:
            case Weather.CONDITION_LIGHT_SNOW:
            case Weather.CONDITION_HEAVY_SNOW:
            case Weather.CONDITION_CHANCE_OF_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW:
            case Weather.CONDITION_FLURRIES:
            case Weather.CONDITION_ICE_SNOW:
            case Weather.CONDITION_WINTRY_MIX:
            case Weather.CONDITION_LIGHT_RAIN_SNOW:
            case Weather.CONDITION_HEAVY_RAIN_SNOW:
            case Weather.CONDITION_RAIN_SNOW:
            case Weather.CONDITION_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW:
            case Weather.CONDITION_SLEET:
            case Weather.CONDITION_ICE:
            case Weather.CONDITION_HAIL:
                return :WxSnow;
            case Weather.CONDITION_RAIN:
            case Weather.CONDITION_LIGHT_RAIN:
            case Weather.CONDITION_HEAVY_RAIN:
            case Weather.CONDITION_SCATTERED_SHOWERS:
            case Weather.CONDITION_LIGHT_SHOWERS:
            case Weather.CONDITION_SHOWERS:
            case Weather.CONDITION_HEAVY_SHOWERS:
            case Weather.CONDITION_CHANCE_OF_SHOWERS:
            case Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN:
            case Weather.CONDITION_DRIZZLE:
            case Weather.CONDITION_FREEZING_RAIN:
            case Weather.CONDITION_UNKNOWN_PRECIPITATION:
                return :WxRain;
        }
        return :WxCloudy;
    }
}
