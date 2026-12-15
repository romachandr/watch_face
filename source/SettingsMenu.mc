import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

// On-device settings menu: a sideloaded watch face (not from the store)
// has no settings in Garmin Connect. Selecting an item cycles its value.
class SettingsMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.SettingsTitle) as String});
        // manual weather and air quality request; the sub-label shows the age of the data
        addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.RefreshTitle) as String,
            Settings.dataAge(), :Refresh, null));
        var items = [
            [:SecMode, Rez.Strings.SecModeTitle],
            [:SunMode, Rez.Strings.SunModeTitle],
            [:SlotMode, Rez.Strings.SlotModeTitle],
            [:HrPeriod, Rez.Strings.HrPeriodTitle],
            [:HrMode, Rez.Strings.HrModeTitle],
            [:WxInterval, Rez.Strings.WxIntervalTitle],
            [:AqiIndex, Rez.Strings.AqiIndexTitle],
            [:WindCalm, Rez.Strings.WindCalmTitle],
            [:WindLight, Rez.Strings.WindLightTitle],
            [:WindModerate, Rez.Strings.WindModerateTitle],
            [:WindStrong, Rez.Strings.WindStrongTitle],
            [:Debug, Rez.Strings.DebugTitle]
        ];
        for (var i = 0; i < items.size(); i++) {
            var id = items[i][0] as Symbol;
            addItem(new WatchUi.MenuItem(WatchUi.loadResource(items[i][1] as ResourceId) as String,
                Settings.label(id), id, null));
        }
    }
}

// Setting storage and value options
module Settings {
    function key(id as Symbol) as String {
        if (id == :SunMode) { return "SunMode"; }
        if (id == :SecMode) { return "SecMode"; }
        if (id == :SlotMode) { return "SlotMode"; }
        if (id == :HrPeriod) { return "HrPeriod"; }
        if (id == :HrMode) { return "HrMode"; }
        if (id == :WxInterval) { return "WxInterval"; }
        if (id == :AqiIndex) { return "AqiIndex"; }
        if (id == :WindCalm) { return "WindCalm"; }
        if (id == :WindLight) { return "WindLight"; }
        if (id == :WindModerate) { return "WindModerate"; }
        if (id == :Debug) { return "Debug"; }
        return "WindStrong";
    }

    // Cycled options
    function options(id as Symbol) as Array<Numeric> {
        if (id == :SunMode || id == :HrMode || id == :SlotMode || id == :AqiIndex || id == :Debug) { return [0, 1]; }
        if (id == :HrPeriod) { return [1, 2, 4]; }
        if (id == :SecMode) { return [0, 1, 2]; }
        if (id == :WxInterval) { return [15, 30, 60]; }
        if (id == :WindCalm) { return [0.5, 1.0, 1.5, 2.0, 3.0]; }
        if (id == :WindLight) { return [3.0, 4.0, 5.0, 6.0, 7.0]; }
        if (id == :WindModerate) { return [8.0, 10.0, 12.0, 14.0, 16.0]; }
        return [12.0, 15.0, 18.0, 20.0, 25.0];
    }

    function defaultValue(id as Symbol) as Numeric {
        if (id == :HrPeriod) { return 4; }
        if (id == :WxInterval) { return 30; }
        if (id == :WindCalm) { return 1.5; }
        if (id == :WindLight) { return 5.0; }
        if (id == :WindModerate) { return 10.0; }
        if (id == :WindStrong) { return 15.0; }
        return 0;
    }

    function value(id as Symbol) as Numeric {
        var v = Application.Properties.getValue(key(id));
        if (v instanceof Number || v instanceof Float || v instanceof Double) {
            return v as Numeric;
        }
        return defaultValue(id);
    }

    // Wind thresholds [calm, light, moderate, strong], m/s
    function windThresholds() as Array<Float> {
        return [value(:WindCalm).toFloat(), value(:WindLight).toFloat(),
                value(:WindModerate).toFloat(), value(:WindStrong).toFloat()];
    }

    function label(id as Symbol) as String {
        var v = value(id);
        if (id == :SunMode) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.SunModeAt : Rez.Strings.SunModeLeft) as String;
        }
        if (id == :HrMode) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.HrModeMax : Rez.Strings.HrModeAvg) as String;
        }
        if (id == :SecMode) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.SecAwake : (v == 2) ? Rez.Strings.SecOff : Rez.Strings.SecAlways) as String;
        }
        if (id == :SlotMode) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.SlotNotifications : Rez.Strings.SlotWeatherSource) as String;
        }
        if (id == :AqiIndex) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.AqiEU : Rez.Strings.AqiUS) as String;
        }
        if (id == :Debug) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.On : Rez.Strings.Off) as String;
        }
        if (id == :HrPeriod) {
            return WatchUi.loadResource((v == 1) ? Rez.Strings.Hours1 : (v == 2) ? Rez.Strings.Hours2 : Rez.Strings.Hours4) as String;
        }
        if (id == :WxInterval) {
            return WatchUi.loadResource((v == 15) ? Rez.Strings.Min15 : (v == 60) ? Rez.Strings.Min60 : Rez.Strings.Min30) as String;
        }
        return v.toFloat().format("%.1f") + " " + (WatchUi.loadResource(Rez.Strings.MetersPerSecond) as String);
    }

    // Age of the Open-Meteo weather and air quality data, for the manual update item
    function dataAge() as String {
        var wx = Application.Storage.getValue("wx");
        var now = Time.now().value();
        var w = "--";
        var a = "--";
        var noAir = false;
        if (wx instanceof Dictionary) {
            var ts = wx["ts"];
            if (ts instanceof Number) { w = age(now - ts); }
            var aq = wx["aqTs"];
            if (aq instanceof Number) { a = age(now - aq); }
            var err = wx["aqErr"];
            noAir = (err instanceof Number && err == 2);
        }
        if (noAir) {
            return Lang.format(WatchUi.loadResource(Rez.Strings.RefreshAgeNoAir) as String, [w]);
        }
        return Lang.format(WatchUi.loadResource(Rez.Strings.RefreshAge) as String, [w, a]);
    }

    // Short age for the sub-label (at most 18 characters in total): "12m", "3h", "--" from a day on
    function age(sec as Number) as String {
        var m = (sec < 0) ? 0 : sec / 60;
        if (m < 60) {
            return Lang.format(WatchUi.loadResource(Rez.Strings.AgeMin) as String, [m.format("%d")]);
        }
        if (m < 24 * 60) {
            return Lang.format(WatchUi.loadResource(Rez.Strings.AgeHour) as String, [(m / 60).format("%d")]);
        }
        return "--";
    }

    // Sub-label after a manual request: in how many minutes the request runs
    function requested(at as Time.Moment?) as String {
        if (at == null) {
            return WatchUi.loadResource(Rez.Strings.RefreshFailed) as String;
        }
        var s = at.value() - Time.now().value();
        var m = (s <= 30) ? 0 : (s + 59) / 60;
        return Lang.format(WatchUi.loadResource(Rez.Strings.RefreshQueued) as String, [m.format("%d")]);
    }

    // Next value in the cycle: the nearest option above the current one, otherwise the first
    function next(id as Symbol) as Numeric {
        var opts = options(id);
        var v = value(id).toFloat();
        for (var i = 0; i < opts.size(); i++) {
            if (opts[i].toFloat() > v + 0.01) {
                return opts[i];
            }
        }
        return opts[0];
    }
}

class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId() as Symbol;
        if (id == :Refresh) {
            // Connect IQ allows a background run at most every 5 minutes: the request runs at the earliest moment
            var at = (Application.getApp() as WatchFaceApp).scheduleWeather(true);
            item.setSubLabel(Settings.requested(at));
            WatchUi.requestUpdate();
            return;
        }
        var nv = Settings.next(id);
        // wind thresholds are floats, everything else is an integer
        if (id == :WindCalm || id == :WindLight || id == :WindModerate || id == :WindStrong) {
            Application.Properties.setValue(Settings.key(id), nv.toFloat());
        } else {
            Application.Properties.setValue(Settings.key(id), nv.toNumber());
        }
        item.setSubLabel(Settings.label(id));
        if (id == :WxInterval) {
            // reschedule the background weather task for the new interval
            (Application.getApp() as WatchFaceApp).scheduleWeather(false);
        }
        WatchUi.requestUpdate();
    }
}
