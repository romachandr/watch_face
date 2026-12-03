import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.SensorHistory;
import Toybox.Time;

// Heart rate histogram 50x20: full-height Y axis on the left, X axis at the bottom,
// 49 solid 1 px bars. An empty graph shows only the axes.
// Settings: HrPeriod (1/2/4 h), HrMode (0 = average, 1 = maximum per bar).
class HrGraph {
    private const COLS = 49;
    private const H = 20;               // height including the X axis
    private const REFRESH = 300;        // recalculated every 5 minutes

    private var _bars as Array<Number>?;
    private var _min as Number = 0;
    private var _max as Number = 0;
    private var _updated as Number = 0;
    private var _period as Number = 0;
    private var _mode as Number = -1;

    function initialize() {
    }

    private function setting(key as String, def as Number) as Number {
        var v = Application.Properties.getValue(key);
        return (v instanceof Number) ? v : def;
    }

    // Recalculate the history every REFRESH seconds or when settings change
    function update() as Void {
        var now = Time.now().value();
        var period = setting("HrPeriod", 4) * 3600;
        var mode = setting("HrMode", 0);
        if (_updated != 0 && now - _updated < REFRESH && period == _period && mode == _mode) {
            return;
        }
        _updated = now;
        _period = period;
        _mode = mode;
        _bars = null;
        if (!(Toybox has :SensorHistory) || !(SensorHistory has :getHeartRateHistory)) {
            return;
        }
        var it = SensorHistory.getHeartRateHistory({
            :period => new Time.Duration(period),
            :order => SensorHistory.ORDER_OLDEST_FIRST
        });
        var sum = new Array<Number>[COLS];
        var cnt = new Array<Number>[COLS];
        var mx = new Array<Number>[COLS];
        for (var i = 0; i < COLS; i++) {
            sum[i] = 0;
            cnt[i] = 0;
            mx[i] = 0;
        }
        var start = now - period;
        var sample = it.next();
        while (sample != null) {
            var data = sample.data;
            var when = sample.when;
            if (data != null && when != null) {
                var v = (data as Numeric).toNumber();
                if (v > 0) {
                    var c = ((when.value() - start) * COLS / period).toNumber();
                    if (c < 0) { c = 0; }
                    if (c >= COLS) { c = COLS - 1; }
                    sum[c] += v;
                    cnt[c] += 1;
                    if (v > mx[c]) { mx[c] = v; }
                }
            }
            sample = it.next();
        }
        // bar value; gaps inside the data are filled with the previous value
        var bars = new Array<Number>[COLS];
        var prev = 0;
        var lo = 999;
        var hi = 0;
        for (var i = 0; i < COLS; i++) {
            var v = 0;
            if (cnt[i] > 0) {
                v = (mode == 1) ? mx[i] : (sum[i] + cnt[i] / 2) / cnt[i];
            } else {
                v = prev;
            }
            bars[i] = v;
            if (v > 0) {
                prev = v;
                if (v < lo) { lo = v; }
                if (v > hi) { hi = v; }
            }
        }
        if (hi > 0) {
            _bars = bars;
            _min = lo;
            _max = hi;
        }
    }

    // x, y = top-left corner of the 50x20 area; max/min labels on the left, right-aligned to the axis
    function draw(dc as Dc, x as Number, y as Number, fontXS as Graphics.FontType) as Void {
        dc.fillRectangle(x, y, 1, H);
        dc.fillRectangle(x, y + H - 1, COLS + 1, 1);
        var bars = _bars;
        if (bars == null) {
            return;
        }
        var range = _max - _min;
        var top = H - 1;                 // available bar height above the X axis
        for (var i = 0; i < COLS; i++) {
            var v = bars[i];
            if (v <= 0) {
                continue;
            }
            // minimum = 2 px, maximum = full height
            var h = (range > 0) ? 2 + (v - _min) * (top - 2) / range : top;
            dc.fillRectangle(x + 1 + i, y + H - 1 - h, 1, h);
        }
        // top label at the top of the graph, bottom label at the X axis; right edge 5 px left of the axis
        dc.drawText(x - 3, y, fontXS, _max.format("%d"), Graphics.TEXT_JUSTIFY_RIGHT);
        dc.drawText(x - 3, y + 12, fontXS, _min.format("%d"), Graphics.TEXT_JUSTIFY_RIGHT);
    }
}
