using Toybox.Application as App;
using Toybox.Lang;

// Reads the Connect IQ settings and holds the athlete profile.
// Every value has a manual fallback, so the field works without the coach service.
class Config {

    // main number: ordered list of metrics the big number cycles through
    var mainMetrics as Array = ["power", "speed", "hr"];
    var primary as Number = 0;
    var smoothing as Number = 3;

    // athlete profile
    var ftp as Float = 250.0;
    var cp as Float = 250.0;
    var wprime as Float = 20000.0;
    var profileVersion as Number = 0;
    var profileDate as String = "-";

    // display
    var theme as String = "auto";
    var lightTheme as Boolean = false;

    // pages
    var pageEnabled as Dictionary = {};
    var tiles as Array = ["time", "distance", "kj", "cadence"];

    // body
    var carbTargetGh as Number = 90;
    var eatReminderKj as Number = 300;
    var bottleMl as Number = 750;

    function initialize() {
        load();
    }

    function load() as Void {
        mainMetrics = _getString("mainMetrics", "power,speed,hr").split(",");
        if (mainMetrics.size() == 0) {
            mainMetrics = ["power"];
        }
        if (primary >= mainMetrics.size()) {
            primary = 0;
        }
        smoothing = _getNumber("powerSmoothing", 3);

        ftp = _getNumber("ftp", 250.0);
        var cpRaw = _getNumber("cp", 0.0);
        cp = (cpRaw > 0) ? cpRaw : ftp;
        wprime = _getNumber("wprime", 20000.0);
        profileVersion = _getNumber("profileVersion", 0);
        profileDate = _getString("profileDate", "-");

        theme = _getString("theme", "auto");

        pageEnabled = {
            :ride     => _getBool("pageRide", true),
            :effort   => _getBool("pageEffort", true),
            :weather  => _getBool("pageWeather", false),
            :lap      => _getBool("pageLap", true),
            :analysis => _getBool("pageAnalysis", true),
            :body     => _getBool("pageBody", false),
            :workout  => _getBool("pageWorkout", true),
            :bike     => _getBool("pageBike", true)
        };

        tiles = [
            _getString("tile1", "time"),
            _getString("tile2", "distance"),
            _getString("tile3", "kj"),
            _getString("tile4", "cadence")
        ];

        carbTargetGh = _getNumber("carbTargetGh", 90);
        eatReminderKj = _getNumber("eatReminderKj", 300);
        bottleMl = _getNumber("bottleMl", 750);
    }

    // Zone from percentage of CP: Z1 <55%, Z2 55-75, Z3 76-90, Z4 91-105,
    // Z5 106-120, Z6 121-150, Z7 >150.
    function zoneOf(power as Float) as Number {
        var base = (cp > 0) ? cp : 250.0;
        var pct = power / base * 100.0;
        if (pct < 55.0) { return 0; }
        if (pct < 76.0) { return 1; }
        if (pct < 91.0) { return 2; }
        if (pct < 106.0) { return 3; }
        if (pct < 121.0) { return 4; }
        if (pct < 151.0) { return 5; }
        return 6;
    }

    function zoneLow(zone as Number) as Float {
        var base = (cp > 0) ? cp : 250.0;
        var factor = [0.0, 0.55, 0.76, 0.91, 1.06, 1.21, 1.51];
        return base * factor[zone];
    }

    hidden function _getString(key as String, def as String) as String {
        var v = App.Properties.getValue(key);
        if (v == null) { return def; }
        return v.toString();
    }

    // Properties are Object, so every read needs a cast before use.
    hidden function _getNumber(key as String, def as Float) as Float {
        var v = App.Properties.getValue(key);
        if (v instanceof Lang.Number) {
            return (v as Lang.Number).toFloat();
        }
        return def;
    }

    hidden function _getBool(key as String, def as Boolean) as Boolean {
        var v = App.Properties.getValue(key);
        if (v instanceof Lang.Boolean) {
            return v as Lang.Boolean;
        }
        return def;
    }
}
