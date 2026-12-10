import Toybox.Activity;
import Toybox.Application;
import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Watch face view: time, seconds, heart rate, date, steps, calories, battery, progress bars,
// status icons, heart rate histogram, sunset/sunrise, moon phase, weather, wind,
// air quality.
class WatchFaceView extends WatchUi.WatchFace {

    private var _fontXL as Graphics.FontType = Graphics.FONT_NUMBER_THAI_HOT;
    private var _fontL as Graphics.FontType = Graphics.FONT_NUMBER_MILD;
    private var _fontM as Graphics.FontType = Graphics.FONT_XTINY;
    private var _fontXS as Graphics.FontType = Graphics.FONT_XTINY;
    private var _lastHrText as String = "";
    private var _awake as Boolean = true;      // wrist raised (high power mode)
    // cache for the per-second onPartialUpdate (refreshed once a minute in onUpdate):
    // reading settings and DeviceSettings every second would eat the power budget
    private var _secMode as Number = 0;
    private var _slotMode as Number = 0;
    private var _phoneConnected as Boolean = true;
    private var _notifCount as Number = 0;
    private var _isDay as Boolean = true;
    private var _wxSource as Symbol? = null;     // weather source for the O/G mark
    private var _icons as Dictionary<Symbol, WatchUi.BitmapResource> = {};
    private var _hrGraph as HrGraph = new HrGraph();
    private var _moonDay as Number = -1;
    private var _moonBmp as WatchUi.BitmapResource? = null;
    private var _debug as Boolean = false;       // Debug setting: coordinates instead of the date, cycling wind arrow
    private var _wxLocChecked as Boolean = false; // stored weather position checked after start

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _fontXL = WatchUi.loadResource(Rez.Fonts.DigitsXL) as WatchUi.FontResource;
        _fontL = WatchUi.loadResource(Rez.Fonts.DigitsL) as WatchUi.FontResource;
        _fontM = WatchUi.loadResource(Rez.Fonts.DigitsM) as WatchUi.FontResource;
        _fontXS = WatchUi.loadResource(Rez.Fonts.DigitsXS) as WatchUi.FontResource;
        _icons = {
            :steps => WatchUi.loadResource(Rez.Drawables.IconSteps) as WatchUi.BitmapResource,
            :kcal => WatchUi.loadResource(Rez.Drawables.IconKcal) as WatchUi.BitmapResource,
            :bt => WatchUi.loadResource(Rez.Drawables.IconBluetooth) as WatchUi.BitmapResource,
            :notify => WatchUi.loadResource(Rez.Drawables.IconNotify) as WatchUi.BitmapResource,
            :alarm => WatchUi.loadResource(Rez.Drawables.IconAlarm) as WatchUi.BitmapResource,
            :stealth => WatchUi.loadResource(Rez.Drawables.IconStealth) as WatchUi.BitmapResource,
            :o2 => WatchUi.loadResource(Rez.Drawables.IconO2) as WatchUi.BitmapResource,
            :srcO => WatchUi.loadResource(Rez.Drawables.IconSrcO) as WatchUi.BitmapResource,
            :srcG => WatchUi.loadResource(Rez.Drawables.IconSrcG) as WatchUi.BitmapResource,
            :WxClearDay => WatchUi.loadResource(Rez.Drawables.WxClearDay) as WatchUi.BitmapResource,
            :WxClearNight => WatchUi.loadResource(Rez.Drawables.WxClearNight) as WatchUi.BitmapResource,
            :WxPartlyDay => WatchUi.loadResource(Rez.Drawables.WxPartlyDay) as WatchUi.BitmapResource,
            :WxPartlyNight => WatchUi.loadResource(Rez.Drawables.WxPartlyNight) as WatchUi.BitmapResource,
            :WxCloudy => WatchUi.loadResource(Rez.Drawables.WxCloudy) as WatchUi.BitmapResource,
            :WxRain => WatchUi.loadResource(Rez.Drawables.WxRain) as WatchUi.BitmapResource,
            :WxSnow => WatchUi.loadResource(Rez.Drawables.WxSnow) as WatchUi.BitmapResource,
            :WxThunder => WatchUi.loadResource(Rez.Drawables.WxThunder) as WatchUi.BitmapResource,
            :WxFog => WatchUi.loadResource(Rez.Drawables.WxFog) as WatchUi.BitmapResource,
            :sunset => WatchUi.loadResource(Rez.Drawables.IconSunset) as WatchUi.BitmapResource,
            :sunrise => WatchUi.loadResource(Rez.Drawables.IconSunrise) as WatchUi.BitmapResource
        };
    }

    function onUpdate(dc as Dc) as Void {
        var clock = System.getClockTime();

        refreshCache();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        drawTime(dc, clock);
        if (secondsVisible(true)) {
            drawSeconds(dc, clock.sec);
        }
        drawHeartRate(dc);
        drawDate(dc);
        drawActivity(dc);
        drawBattery(dc);
        drawSunMoon(dc);
        drawWeather(dc);
        drawAir(dc);
        drawStatus(dc);      // after weather: the stealth slot shows the weather source letter
        _hrGraph.update();
        _hrGraph.draw(dc, Layout.GRAPH_X, Layout.GRAPH_Y, _fontXS);
    }

    // --- time ---
    private function drawTime(dc as Dc, clock as System.ClockTime) as Void {
        var hour = clock.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        var text = hour.format("%02d") + ":" + clock.min.format("%02d");
        dc.drawText(Layout.TIME_X, Layout.TIME_Y, _fontXL, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // --- seconds: SecMode setting (0 always, 1 when wrist raised, 2 hidden) ---
    // fullUpdate: called from onUpdate (respects wrist state); otherwise from onPartialUpdate
    private function secondsVisible(fullUpdate as Boolean) as Boolean {
        if (_secMode == 2) { return false; }
        if (_secMode == 1) { return fullUpdate && _awake; }
        return true;
    }

    private function refreshCache() as Void {
        var m = Application.Properties.getValue("SecMode");
        _secMode = (m instanceof Number) ? m : 0;
        m = Application.Properties.getValue("SlotMode");
        _slotMode = (m instanceof Number) ? m : 0;
        var ds = System.getDeviceSettings();
        _phoneConnected = ds.phoneConnected;
        _notifCount = ds.notificationCount;
        m = Application.Properties.getValue("Debug");
        _debug = (m instanceof Number && m == 1);
    }

    // --- seconds ---
    private function drawSeconds(dc as Dc, sec as Number) as Void {
        dc.drawText(Layout.SEC_X, Layout.SEC_Y, _fontL, sec.format("%02d"), Graphics.TEXT_JUSTIFY_LEFT);
    }

    // --- heart rate in the subscreen ---
    private function heartRateText() as String {
        var hr = currentHeartRate();
        return (hr != null) ? hr.format("%d") : "--";
    }

    private function drawHeartRate(dc as Dc) as Void {
        var text = heartRateText();
        _lastHrText = text;
        // width without the trailing letter spacing (3 px in the L font)
        var w = dc.getTextWidthInPixels(text, _fontL) - 3;
        dc.drawText(Layout.HR_CX - w / 2, Layout.HR_Y, _fontL, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // --- per-second update in low power mode: seconds and heart rate only ---
    function onPartialUpdate(dc as Dc) as Void {
        var sec = System.getClockTime().sec;
        if (secondsVisible(false)) {
            clearArea(dc, Layout.SEC_CLIP_X, Layout.SEC_CLIP_Y, Layout.SEC_CLIP_W, Layout.SEC_CLIP_H);
            drawSeconds(dc, sec);
            dc.clearClip();
        }

        // stealth icon blinking - only while the phone is disconnected (otherwise the slot is static until onUpdate)
        if (!_phoneConnected) {
            clearArea(dc, Layout.ICON_STEALTH_X, Layout.ICON_STEALTH_Y, Layout.ICON_STEALTH_W, Layout.ICON_STEALTH_H);
            drawStealth(dc, sec);
            dc.clearClip();
        }

        // debug: the wind arrow goes through all directions and levels, one step per second
        if (_debug) {
            clearArea(dc, Layout.WIND_X, Layout.WIND_Y, WindArrow.SIZE, WindArrow.SIZE);
            drawDebugArrow(dc, sec);
            dc.clearClip();
        }

        // redraw heart rate only when it changed (saves power budget)
        var text = heartRateText();
        if (!text.equals(_lastHrText)) {
            clearArea(dc, Layout.HR_CLIP_X, Layout.HR_CLIP_Y, Layout.HR_CLIP_W, Layout.HR_CLIP_H);
            drawHeartRate(dc);
            dc.clearClip();
        }
    }

    // clip drawing to the area and clear it to black
    private function clearArea(dc as Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        dc.setClip(x, y, w, h);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.fillRectangle(x, y, w, h);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }

    private function currentHeartRate() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }
        if (ActivityMonitor has :getHeartRateHistory) {
            var it = ActivityMonitor.getHeartRateHistory(1, true);
            var sample = it.next();
            if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
                return sample.heartRate;
            }
        }
        return null;
    }

    // --- date (system font); in debug mode: stored coordinates and Open-Meteo data age, minutes ---
    private function drawDate(dc as Dc) as Void {
        if (_debug) {
            var loc = LocationStore.get();
            var text = (loc != null) ? loc[0].format("%.2f") + " " + loc[1].format("%.2f") : "no loc";
            var wx = Application.Storage.getValue("wx");
            var ts = (wx instanceof Dictionary) ? wx["ts"] : null;
            text += " " + ((ts instanceof Number) ? ((Time.now().value() - ts) / 60).format("%d") + "m" : "--");
            dc.drawText(Layout.DATE_X, Layout.DATE_Y, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        var info = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var text = Lang.format("$1$ $2$ $3$", [info.day_of_week, info.day.format("%02d"), info.month]);
        dc.drawText(Layout.DATE_X, Layout.DATE_Y, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // --- steps, calories, steps bar ---
    private function drawActivity(dc as Dc) as Void {
        var info = ActivityMonitor.getInfo();
        var steps = (info.steps != null) ? info.steps as Number : 0;
        var goal = (info.stepGoal != null) ? info.stepGoal as Number : 0;
        var kcal = (info.calories != null) ? info.calories as Number : 0;

        drawIcon(dc, :steps, Layout.ICON_STEPS_X, Layout.ICON_STEPS_Y);
        drawIcon(dc, :kcal, Layout.ICON_KCAL_X, Layout.ICON_KCAL_Y);
        dc.drawText(Layout.STEPS_X, Layout.STEPS_Y, _fontM, steps.format("%d"), Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(Layout.KCAL_X, Layout.KCAL_Y, _fontM, kcal.format("%d"), Graphics.TEXT_JUSTIFY_LEFT);

        if (goal > 0) {
            var p = steps.toFloat() / goal;
            drawBar(dc, Layout.STEPS_BAR_Y, Layout.STEPS_BAR_MAX, p);
        }
    }

    private function drawBar(dc as Dc, y as Number, maxLen as Number, p as Float) as Void {
        if (p > 1.0) {
            p = 1.0;
        }
        var len = Math.round(maxLen * p).toNumber();
        if (len > 0) {
            dc.fillRectangle(Layout.BAR_X, y, len, Layout.BAR_H);
        }
    }

    // --- battery: 17x11 icon and percentage ---
    private function drawBattery(dc as Dc) as Void {
        var battery = System.getSystemStats().battery;
        var x = Layout.BATT_ICON_X;
        var y = Layout.BATT_ICON_Y;
        // 15x11 body with cut corners
        dc.fillRectangle(x + 1, y, 13, 1);
        dc.fillRectangle(x + 1, y + 10, 13, 1);
        dc.fillRectangle(x, y + 1, 1, 9);
        dc.fillRectangle(x + 14, y + 1, 1, 9);
        // centered 2x5 terminal
        dc.fillRectangle(x + 15, y + 3, 2, 5);
        // 11x7 fill with a 1 px gap
        var fill = Math.round(11 * battery / 100.0).toNumber();
        if (fill > 11) { fill = 11; }
        if (fill > 0) {
            dc.fillRectangle(x + 2, y + 2, fill, 7);
        }
        dc.drawText(Layout.BATT_X, Layout.BATT_Y, _fontM, battery.format("%d"), Graphics.TEXT_JUSTIFY_LEFT);
    }

    // --- sun: time to sunset (day) or sunrise (night), daylight bar; Moon ---
    private function drawSunMoon(dc as Dc) as Void {
        // the position moved (or the stored weather is for another place): fetch weather now
        var moved = LocationStore.update();
        if (moved || !_wxLocChecked) {
            _wxLocChecked = true;
            var wx = Application.Storage.getValue("wx");
            if (moved || (wx instanceof Dictionary && !LocationStore.matches(wx))) {
                (Application.getApp() as WatchFaceApp).scheduleWeather(true);
            }
        }
        var now = Time.now().value();
        var loc = LocationStore.get();

        // the Moon depends only on the hemisphere, not on the position
        var southern = (loc != null && loc[0] < 0.0);
        var md = MoonPhase.day(now, southern);
        if (md != _moonDay || _moonBmp == null) {
            _moonBmp = WatchUi.loadResource(MoonPhase.resourceId(md)) as WatchUi.BitmapResource;
            _moonDay = md;
        }
        dc.drawBitmap(Layout.MOON_X, Layout.MOON_Y, _moonBmp as WatchUi.BitmapResource);

        if (loc == null) {
            drawIcon(dc, :sunset, Layout.SUN_ICON_X, Layout.SUN_ICON_Y);
            dc.drawText(Layout.SUNTIME_X, Layout.SUNTIME_Y, _fontM, "--:--", Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        var lat = loc[0].toDouble();
        var lon = loc[1].toDouble();
        var noon = Time.today().value() + 12 * 3600;
        var today = SunCalc.compute(noon, lat, lon);

        if (today instanceof Number) {
            // polar day or polar night
            var polarDay = (today == SunCalc.POLAR_DAY);
            drawIcon(dc, polarDay ? :sunset : :sunrise, Layout.SUN_ICON_X, Layout.SUN_ICON_Y);
            dc.drawText(Layout.SUNTIME_X, Layout.SUNTIME_Y, _fontM, "--:--", Graphics.TEXT_JUSTIFY_LEFT);
            drawBar(dc, Layout.SUN_BAR_Y, Layout.SUN_BAR_MAX, polarDay ? 1.0 : 0.0);
            _isDay = polarDay;
            return;
        }

        var rs = today as Array<Number>;
        var rise = rs[0];
        var set = rs[1];
        var from;
        var target;
        var isDay = false;
        if (now < rise) {
            // night before dawn: from yesterday's sunset to today's sunrise
            var y = SunCalc.compute(noon - 86400, lat, lon);
            from = (y instanceof Array) ? (y as Array<Number>)[1] : rise - 12 * 3600;
            target = rise;
        } else if (now < set) {
            from = rise;
            target = set;
            isDay = true;
        } else {
            // night after sunset: until tomorrow's sunrise
            var t = SunCalc.compute(noon + 86400, lat, lon);
            from = set;
            target = (t instanceof Array) ? (t as Array<Number>)[0] : set + 12 * 3600;
        }

        var text;
        var mode = Application.Properties.getValue("SunMode");
        if (mode instanceof Number && mode == 1) {
            text = clockText(target);           // event time
        } else {
            _isDay = isDay;
        var left = target - now;            // time left
            text = (left / 3600).format("%d") + ":" + ((left % 3600) / 60).format("%02d");
        }
        drawIcon(dc, isDay ? :sunset : :sunrise, Layout.SUN_ICON_X, Layout.SUN_ICON_Y);
        dc.drawText(Layout.SUNTIME_X, Layout.SUNTIME_Y, _fontM, text, Graphics.TEXT_JUSTIFY_LEFT);

        var span = target - from;
        if (span > 0) {
            drawBar(dc, Layout.SUN_BAR_Y, Layout.SUN_BAR_MAX, (now - from).toFloat() / span);
        }
    }

    // Local time of a unix moment in the clock format (12/24 h, leading zero like the main time)
    private function clockText(unix as Number) as String {
        var info = Gregorian.info(new Time.Moment(unix), Time.FORMAT_SHORT);
        var hour = info.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%02d") + ":" + info.min.format("%02d");
    }

    // --- weather: icon, temperature, wind arrow ---
    private function drawWeather(dc as Dc) as Void {
        var wx = WeatherInfo.current(_isDay);
        _wxSource = (wx != null) ? wx.source : null;
        if (wx == null) {
            dc.drawText(Layout.TEMP_X, Layout.TEMP_Y, _fontM, "--", Graphics.TEXT_JUSTIFY_LEFT);
            return;
        }
        drawIcon(dc, wx.icon, Layout.WX_ICON_X, Layout.WX_ICON_Y);
        var t = wx.temp;
        if (t != null) {
            if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
                t = t * 9.0 / 5.0 + 32.0;
            }
            var text = Math.round(t).toNumber().format("%d") + "°";
            dc.drawText(Layout.TEMP_X, Layout.TEMP_Y, _fontM, text, Graphics.TEXT_JUSTIFY_LEFT);
        }
        if (_debug) {
            drawDebugArrow(dc, System.getClockTime().sec);
            return;
        }
        var ws = wx.windSpeed;
        var wd = wx.windFrom;
        if (ws != null) {
            var lvl = WindArrow.level(ws, Settings.windThresholds());
            if (lvl == 0 || wd != null) {
                WindArrow.draw(dc, Layout.WIND_X, Layout.WIND_Y, (wd != null) ? WindArrow.dirIndex(wd) : 0, lvl);
            }
        }
    }

    // debug: direction = sec % 8, level = (sec / 8) % 5 (all 40 variants in 40 seconds)
    private function drawDebugArrow(dc as Dc, sec as Number) as Void {
        WindArrow.draw(dc, Layout.WIND_X, Layout.WIND_Y, sec % 8, (sec / 8) % 5);
    }

    // --- air quality: "O2", value and a 6-segment scale by index category ---
    private function drawAir(dc as Dc) as Void {
        var idx = Application.Properties.getValue("AqiIndex");
        var us = !(idx instanceof Number && idx == 1);
        var aqi = WeatherInfo.airQuality(us);
        if (aqi == null) {
            // diagnostics: request error code, or "--" if the response had no value
            var diag = WeatherInfo.airDiag();
            if (diag != null) {
                drawIcon(dc, :o2, Layout.AQI_LABEL_X, Layout.AQI_LABEL_Y);
                dc.drawText(Layout.AQI_NUM_X, Layout.AQI_Y, _fontXS, diag, Graphics.TEXT_JUSTIFY_LEFT);
            }
            return;
        }
        drawIcon(dc, :o2, Layout.AQI_LABEL_X, Layout.AQI_LABEL_Y);
        var text = aqi.format("%d");
        dc.drawText(Layout.AQI_NUM_X, Layout.AQI_Y, _fontXS, text, Graphics.TEXT_JUSTIFY_LEFT);
        var x = Layout.AQI_NUM_X + dc.getTextWidthInPixels(text, _fontXS) + 3;
        var lvl = WeatherInfo.airLevel(aqi, us);
        for (var i = 0; i < 6; i++) {
            var x0 = x + i * 4;
            if (i < lvl) {
                dc.fillRectangle(x0, Layout.AQI_Y + 2, 3, 5);      // scale 1 px below the value's middle
            } else {
                dc.drawPoint(x0 + 1, Layout.AQI_Y + 4);
            }
        }
    }

    // --- slot below notifications: the stealth icon blinks (1 s out of 3) while the phone
    // is disconnected; otherwise it shows the value chosen by the SlotMode setting:
    // 0 = weather source (O = Open-Meteo, G = Garmin), 1 = notification count ---
    private function drawStealth(dc as Dc, sec as Number) as Void {
        if (!_phoneConnected && sec % 3 == 0) {
            drawIcon(dc, :stealth, Layout.ICON_STEALTH_X, Layout.ICON_STEALTH_Y);
            return;
        }
        if (_slotMode == 1) {
            var n = _notifCount;
            if (n > 0) {
                var text = (n > 99 ? 99 : n).format("%d");
                // XS: 4 px digit, advance 5; centered in the 11x7 slot
                var w = text.length() * 5 - 1;
                var cx = Layout.ICON_STEALTH_X + Layout.ICON_STEALTH_W / 2;
                dc.drawText(cx - w / 2, Layout.ICON_STEALTH_Y, _fontXS, text, Graphics.TEXT_JUSTIFY_LEFT);
            }
        } else if (_wxSource == :openmeteo) {
            drawIcon(dc, :srcO, Layout.ICON_SRC_X, Layout.ICON_SRC_Y);
        } else if (_wxSource == :garmin) {
            drawIcon(dc, :srcG, Layout.ICON_SRC_X, Layout.ICON_SRC_Y);
        }
    }

    // --- Bluetooth, notifications, alarm ---
    private function drawStatus(dc as Dc) as Void {
        var ds = System.getDeviceSettings();
        if (ds.phoneConnected) {
            drawIcon(dc, :bt, Layout.ICON_BT_X, Layout.ICON_BT_Y);
        }
        if (ds.notificationCount > 0) {
            drawIcon(dc, :notify, Layout.ICON_NOTIFY_X, Layout.ICON_NOTIFY_Y);
        }
        if (ds.alarmCount > 0) {
            drawIcon(dc, :alarm, Layout.ICON_ALARM_X, Layout.ICON_ALARM_Y);
        }
        drawStealth(dc, System.getClockTime().sec);
    }

    private function drawIcon(dc as Dc, id as Symbol, x as Number, y as Number) as Void {
        var bmp = _icons[id];
        if (bmp != null) {
            dc.drawBitmap(x, y, bmp);
        }
    }

    // --- power modes ---
    function onExitSleep() as Void {
        _awake = true;
        WatchUi.requestUpdate();
    }

    function onEnterSleep() as Void {
        _awake = false;
        WatchUi.requestUpdate();
    }
}

// Watch face delegate: reports an exceeded per-second update budget.
// The system then stops calling onPartialUpdate; seconds and heart rate
// update once a minute and when the wrist is raised.
class WatchFaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPowerBudgetExceeded(powerInfo as WatchUi.WatchFacePowerInfo) as Void {
        System.println("partial update budget exceeded: avg=" + powerInfo.executionTimeAverage
            + " limit=" + powerInfo.executionTimeLimit);
    }
}
