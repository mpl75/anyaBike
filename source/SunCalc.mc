using Toybox.Math as Math;
using Toybox.Time as Time;

// Sunset calculation for devices without Weather.getSunset (oldApi).
// Reduced to sunrise/sunset only to save memory on 32kB devices.
(:oldApi)
module SunCalc {

    // moment: Time.Moment, pos: [lat, lng] in radians (Position.Location.toRadians())
    // returns sunrise (rise = true) or sunset of the moment's day as Time.Moment,
    // or null when the sun does not set / rise
    (:typecheck(false))
    function event(moment, pos, rise) {
        var lat = pos[0];
        var lng = pos[1];
        var PI2 = Math.PI * 2.0;
        var RAD = Math.PI / 180.0;

        var d = moment.value().toDouble() / Time.Gregorian.SECONDS_PER_DAY - 0.5 + 2440588 - 2451545;
        var n = d - 0.0009 + lng / PI2;
        n = (n > 0 ? n + 0.5 : n - 0.5).toNumber().toFloat();
        var ds = 0.0009 - lng / PI2 + n - 1.1574e-5 * 68;
        var M = 6.240059967 + 0.0172019715 * ds;
        var sinM = Math.sin(M);
        var C = (1.9148 * sinM + 0.02 * Math.sin(2 * M) + 0.0003 * Math.sin(3 * M)) * RAD;
        var L = M + C + 1.796593063 + Math.PI;
        var dec = Math.asin(0.397783703 * Math.sin(L));
        var sin2L = Math.sin(2 * L);
        var Jnoon = 2451545 + ds + 0.0053 * sinM - 0.0069 * sin2L;

        var x = (Math.sin(-0.833 * RAD) - Math.sin(lat) * Math.sin(dec)) / (Math.cos(lat) * Math.cos(dec));
        if (x > 1.0 || x < -1.0) {
            return null;
        }

        ds = 0.0009 + (Math.acos(x) - lng) / PI2 + n - 1.1574e-5 * 68;
        var J = 2451545 + ds + 0.0053 * sinM - 0.0069 * sin2L;
        if (rise) {
            // sunrise is symmetric to sunset around solar noon
            J = Jnoon - (J - Jnoon);
        }
        return new Time.Moment((J + 0.5 - 2440588) * Time.Gregorian.SECONDS_PER_DAY);
    }
}
