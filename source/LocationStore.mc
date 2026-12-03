import Toybox.Activity;
import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.Weather;

// Last known position (degrees), persisted between runs.
module LocationStore {
    const KEY = "loc";

    function update() as Void {
        var loc = null as Position.Location?;
        var ai = Activity.getActivityInfo();
        if (ai != null && ai.currentLocation != null) {
            loc = ai.currentLocation;
        }
        if (loc == null && (Toybox has :Weather)) {
            var cc = Weather.getCurrentConditions();
            if (cc != null && cc.observationLocationPosition != null) {
                loc = cc.observationLocationPosition;
            }
        }
        if (loc == null) {
            var pi = Position.getInfo();
            if (pi.position != null && pi.accuracy != Position.QUALITY_NOT_AVAILABLE) {
                loc = pi.position;
            }
        }
        if (loc == null) {
            return;
        }
        var d = loc.toDegrees();
        var lat = d[0].toFloat();
        var lon = d[1].toFloat();
        // 180/180 means an unknown position
        if (lat > 90.0 || lat < -90.0 || (lat == 0.0 && lon == 0.0)) {
            return;
        }
        var old = get();
        if (old != null && (old[0] - lat).abs() < 0.01 && (old[1] - lon).abs() < 0.01) {
            return;
        }
        Application.Storage.setValue(KEY, [lat, lon]);
    }

    function get() as Array<Float>? {
        var v = Application.Storage.getValue(KEY);
        if (v instanceof Array && v.size() == 2) {
            return v as Array<Float>;
        }
        return null;
    }
}
