import Toybox.Lang;
import Toybox.Math;

// Sunrise and sunset from the sunrise equation (NOAA, about 1 minute accuracy).
module SunCalc {
    const J2000 = 2451545.0d;
    const UNIX_JD = 2440587.5d;
    const RAD = 0.017453292519943295d;

    const POLAR_NIGHT = 0;
    const POLAR_DAY = 1;

    function norm360(x as Double) as Double {
        return x - 360.0d * Math.floor(x / 360.0d);
    }

    // noonUnix = a moment near local noon of the wanted day.
    // Returns [sunrise, sunset] in unix seconds, or POLAR_DAY / POLAR_NIGHT.
    function compute(noonUnix as Number, lat as Double, lon as Double) as Array<Number> or Number {
        var jd = noonUnix.toDouble() / 86400.0d + UNIX_JD;
        // the day whose solar noon is closest to local noon
        var n = Math.round(jd - J2000 + lon / 360.0d).toDouble();
        var jStar = n - lon / 360.0d;
        var m = norm360(357.5291d + 0.98560028d * jStar);
        var mr = m * RAD;
        var c = 1.9148d * Math.sin(mr) + 0.02d * Math.sin(2 * mr) + 0.0003d * Math.sin(3 * mr);
        var lambda = norm360(m + c + 180.0d + 102.9372d) * RAD;
        var jTransit = J2000 + jStar + 0.0053d * Math.sin(mr) - 0.0069d * Math.sin(2 * lambda);
        var sinD = Math.sin(lambda) * Math.sin(23.4397d * RAD);
        var cosD = Math.sqrt(1.0d - sinD * sinD);
        var phi = lat * RAD;
        var cosW = (Math.sin(-0.833d * RAD) - Math.sin(phi) * sinD) / (Math.cos(phi) * cosD);
        if (cosW < -1.0d) {
            return POLAR_DAY;
        }
        if (cosW > 1.0d) {
            return POLAR_NIGHT;
        }
        var w = Math.acos(cosW) / RAD / 360.0d;
        var rise = ((jTransit - w - UNIX_JD) * 86400.0d).toNumber();
        var set = ((jTransit + w - UNIX_JD) * 86400.0d).toNumber();
        return [rise, set];
    }
}
