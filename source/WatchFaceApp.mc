import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// The app class is also loaded in the background process (weather), hence (:background).
// getInitialView and the view are never called in the background.
(:background)
class WatchFaceApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        // no fresh weather: fetch right away, otherwise use the regular interval
        scheduleWeather(!hasFreshWeather());
        return [new WatchFaceView(), new WatchFaceDelegate()];
    }

    // Weather update interval, minutes (WxInterval setting: 15 / 30 / 60)
    function weatherInterval() as Number {
        var v = Application.Properties.getValue("WxInterval");
        return (v instanceof Number && v >= 5) ? v : 30;
    }

    // Whether Open-Meteo data is younger than the update interval
    function hasFreshWeather() as Boolean {
        var wx = Application.Storage.getValue("wx");
        if (wx instanceof Dictionary) {
            // both weather and air quality must be fresh
            var limit = weatherInterval() * 60;
            var now = Time.now().value();
            var ts = wx["ts"];
            var aq = wx["aqTs"];
            return ts instanceof Number && now - ts < limit && aq instanceof Number && now - aq < limit;
        }
        return false;
    }

    // Background weather task schedule.
    // immediate: one-off run "now" (Connect IQ runs it no sooner than 5 minutes
    // after the previous background run); the regular interval is restored after the response.
    // Returns the moment of the one-off run, null otherwise.
    function scheduleWeather(immediate as Boolean) as Time.Moment? {
        if (!(Toybox has :Background)) {
            return null;
        }
        try {
            if (immediate) {
                // Connect IQ does not allow a background run sooner than 5 minutes after
                // the previous one (InvalidBackgroundTimeException): use the earliest allowed moment
                var at = Time.now().add(new Time.Duration(5));
                var last = Background.getLastTemporalEventTime();
                if (last != null) {
                    var earliest = last.add(new Time.Duration(5 * 60 + 5));
                    if (earliest.greaterThan(at)) {
                        at = earliest;
                    }
                }
                Background.registerForTemporalEvent(at);
                return at;
            } else {
                Background.registerForTemporalEvent(new Time.Duration(weatherInterval() * 60));
            }
        } catch (e) {
            // scheduling failed: do not crash the watch face, try the regular interval
            try {
                Background.registerForTemporalEvent(new Time.Duration(weatherInterval() * 60));
            } catch (e2) {
            }
        }
        return null;
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new BackgroundService()];
    }

    // Background task result (weather)
    function onBackgroundData(data as Application.PersistableType) as Void {
        if (data instanceof Dictionary) {
            // merge with stored data: if weather or air quality failed, the previous values stay
            var old = Application.Storage.getValue("wx");
            var merged = (old instanceof Dictionary) ? old : {};
            var keys = data.keys();
            for (var i = 0; i < keys.size(); i++) {
                merged[keys[i]] = data[keys[i]];
            }
            Application.Storage.setValue("wx", merged as Dictionary<String, Application.PropertyValueType>);
            WatchUi.requestUpdate();
        }
        // after a one-off run (and after every response) use the regular interval
        scheduleWeather(false);
    }

    // On-device settings menu (watch face selection -> Customize)
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        return [new SettingsMenu(), new SettingsMenuDelegate()];
    }

    // Settings changed in Garmin Connect
    function onSettingsChanged() as Void {
        scheduleWeather(false);
        WatchUi.requestUpdate();
    }
}
