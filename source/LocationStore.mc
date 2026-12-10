import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Time;
import Toybox.Weather;

// Last known position (degrees), persisted between runs.
// Sources are compared by age, the freshest one wins:
//   - Garmin weather observation point (follows the phone's location);
//   - the watch's own last GPS fix (Position.getInfo, with its time);
//   - the activity location only as a last resort: it has no time and
//     may be left over from an activity that ended long ago.
module LocationStore {
    const KEY = "loc";
    // a move larger than this (degrees, ~10 km) makes the stored weather outdated
    const MOVE = 0.1;

    // Returns true if the position moved by more than MOVE since the last stored one.
    function update() as Boolean {
        var loc = null as Position.Location?;
        var when = -1;
        if (Toybox has :Weather) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) {
                loc = cc.observationLocationPosition;
                when = (cc.observationTime != null) ? (cc.observationTime as Time.Moment).value() : 0;
            }
        }
        var pi = Position.getInfo();
        if (pi.position != null && pi.accuracy != Position.QUALITY_NOT_AVAILABLE) {
            var t = (pi.when != null) ? (pi.when as Time.Moment).value() : 0;
            if (loc == null || t > when) {
                loc = pi.position;
                when = t;
            }
        }
        if (loc == null) {
            var ai = Activity.getActivityInfo();
            if (ai != null && ai.currentLocation != null) {
                loc = ai.currentLocation;
            }
        }
        if (loc == null) {
            return false;
        }
        var d = loc.toDegrees();
        var lat = d[0].toFloat();
        var lon = d[1].toFloat();
        // 180/180 means an unknown position
        if (lat > 90.0 || lat < -90.0 || (lat == 0.0 && lon == 0.0)) {
            return false;
        }
        var old = get();
        if (old != null && (old[0] - lat).abs() < 0.01 && (old[1] - lon).abs() < 0.01) {
            return false;
        }
        Application.Storage.setValue(KEY, [lat, lon]);
        return old == null || (old[0] - lat).abs() > MOVE || (old[1] - lon).abs() > MOVE;
    }

    function get() as Array<Float>? {
        var v = Application.Storage.getValue(KEY);
        if (v instanceof Array && v.size() == 2) {
            return v as Array<Float>;
        }
        return null;
    }

    // Whether stored Open-Meteo data was requested for (about) the current position
    function matches(wx as Dictionary) as Boolean {
        var lat = wx["lat"];
        var lon = wx["lon"];
        var cur = get();
        if (!(lat instanceof Float) || !(lon instanceof Float) || cur == null) {
            return false;   // data from an older version without coordinates: treat as outdated
        }
        return (cur[0] - lat).abs() <= MOVE && (cur[1] - lon).abs() <= MOVE;
    }
}
