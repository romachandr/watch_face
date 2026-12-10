import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Background service: current weather and air quality from Open-Meteo for the last known position.
// The result {"t","c","ws","wd","d","ts","lat","lon","aqUS","aqEU","aqTs","aqErr"} goes to App.onBackgroundData.
// Two requests in a row: weather, then air quality; a failure of one does not affect the other.
(:background)
class BackgroundService extends System.ServiceDelegate {

    private var _lat as String = "";
    private var _lon as String = "";
    private var _latF as Float = 0.0;
    private var _lonF as Float = 0.0;
    private var _result as Dictionary<String, Application.PropertyValueType> = {};

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var loc = Application.Storage.getValue("loc");
        if (!(loc instanceof Array) || loc.size() != 2) {
            Background.exit(null);
            return;
        }
        _latF = (loc[0] as Numeric).toFloat();
        _lonF = (loc[1] as Numeric).toFloat();
        _lat = _latF.format("%.2f");
        _lon = _lonF.format("%.2f");
        _result = {};
        Communications.makeWebRequest(
            "https://api.open-meteo.com/v1/forecast",
            {
                "latitude" => _lat,
                "longitude" => _lon,
                "current" => "temperature_2m,weather_code,wind_speed_10m,wind_direction_10m,is_day",
                "wind_speed_unit" => "ms"
            },
            options(),
            method(:onWeather)
        );
    }

    private function options() as {:method as Communications.HttpRequestMethod, :responseType as Communications.HttpResponseContentType} {
        return {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
    }

    function onWeather(code as Number, data as Dictionary or String or Null) as Void {
        if (code == 200 && data instanceof Dictionary) {
            var cur = data["current"];
            if (cur instanceof Dictionary) {
                _result["t"] = cur["temperature_2m"] as Application.PropertyValueType;
                _result["c"] = cur["weather_code"] as Application.PropertyValueType;
                _result["ws"] = cur["wind_speed_10m"] as Application.PropertyValueType;
                _result["wd"] = cur["wind_direction_10m"] as Application.PropertyValueType;
                _result["d"] = cur["is_day"] as Application.PropertyValueType;
                _result["ts"] = Time.now().value();
                // position of the request: the watch face ignores weather for another place
                _result["lat"] = _latF;
                _result["lon"] = _lonF;
            }
        }
        Communications.makeWebRequest(
            "https://air-quality-api.open-meteo.com/v1/air-quality",
            {
                "latitude" => _lat,
                "longitude" => _lon,
                "current" => "us_aqi,european_aqi"
            },
            options(),
            method(:onAir)
        );
    }

    function onAir(code as Number, data as Dictionary or String or Null) as Void {
        // aqErr: 0 = success, otherwise the response code (HTTP or negative Connect IQ code), for diagnostics
        _result["aqErr"] = code;
        if (code == 200 && data instanceof Dictionary) {
            var cur = data["current"];
            if (cur instanceof Dictionary) {
                _result["aqUS"] = cur["us_aqi"] as Application.PropertyValueType;
                _result["aqEU"] = cur["european_aqi"] as Application.PropertyValueType;
                _result["aqTs"] = Time.now().value();
                _result["aqErr"] = 0;
            } else {
                _result["aqErr"] = 1;   // 200, but no "current" block
            }
        }
        Background.exit(_result);
    }
}
