import Toybox.Application;
import Toybox.Lang;

// Reads the Connect IQ settings and holds the athlete profile.
// The profile values are 0 by default: the Engine derives them from the ride and only a
// manual setting (or the one pushed by the coach) overrides the estimate.
class Config {

    // main number: ordered list of metrics the big number cycles through
    var mainMetrics as Array = ["power", "speed", "hr"];
    var primary as Number = 0;
    var smoothing as Number = 3;

    // athlete profile: 0 means "derive it" (Engine._updateProfile), the manual value wins
    var ftp as Float = 0.0;
    var cp as Float = 0.0;
    var wprime as Float = 0.0;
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
        mainMetrics = _split(_getString("mainMetrics", "power,speed,hr"));
        if (mainMetrics.size() == 0) {
            mainMetrics = ["power"];
        }
        if (primary >= mainMetrics.size()) {
            primary = 0;
        }
        smoothing = _getInt("powerSmoothing", 3);

        ftp = _getFloat("ftp", 0.0);
        cp = _getFloat("cp", 0.0);
        wprime = _getFloat("wprime", 0.0);
        profileVersion = _getInt("profileVersion", 0);
        profileDate = _getString("profileDate", "-");

        // A list setting stores a number, so 0=auto 1=dark 2=light 3=daylight.
        var themeId = _getInt("theme", 0);
        theme = _themeName(themeId);
        if (themeId == 2 || themeId == 3) {
            lightTheme = true;
        } else if (themeId == 1) {
            lightTheme = false;
        }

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

        carbTargetGh = _getInt("carbTargetGh", 90);
        eatReminderKj = _getInt("eatReminderKj", 300);
        bottleMl = _getInt("bottleMl", 750);
    }

    // Zone from percentage of CP: Z1 <55%, Z2 55-75, Z3 76-90, Z4 91-105,
    // Z5 106-120, Z6 121-150, Z7 >150. The base is the effective CP from the engine
    // (manual or estimated), so the zones follow the profile without extra settings.
    function zoneOf(power as Float, base as Float) as Number {
        var b = (base > 0.0) ? base : _cpBase();
        var pct = power / b * 100.0;
        if (pct < 55.0) { return 0; }
        if (pct < 76.0) { return 1; }
        if (pct < 91.0) { return 2; }
        if (pct < 106.0) { return 3; }
        if (pct < 121.0) { return 4; }
        if (pct < 151.0) { return 5; }
        return 6;
    }

    hidden function _themeName(id as Number) as String {
        if (id == 1) { return "dark"; }
        if (id == 2) { return "light"; }
        if (id == 3) { return "sun"; }
        return "auto";
    }

    hidden function _cpBase() as Float {
        return (cp > 0.0) ? cp : 250.0;
    }

    // "power,speed,hr" -> ["power", "speed", "hr"].
    // String.split() does not exist in Monkey C (checked against the 9.2.0 API).
    hidden function _split(text as String) as Array {
        var parts = [];
        var chars = text.toCharArray();
        var token = "";
        for (var i = 0; i < chars.size(); i++) {
            var ch = chars[i] as String;
            if (ch.equals(",")) {
                if (token.length() > 0) {
                    parts.add(token);
                    token = "";
                }
            } else {
                token = token + ch;
            }
        }
        if (token.length() > 0) {
            parts.add(token);
        }
        return parts;
    }

    hidden function _getString(key as String, def as String) as String {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        return v.toString();
    }

    hidden function _getFloat(key as String, def as Float) as Float {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        if (v instanceof Lang.Number) {
            return (v as Lang.Number).toFloat();
        }
        return def;
    }

    hidden function _getInt(key as String, def as Number) as Number {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        if (v instanceof Lang.Number) {
            return (v as Lang.Number).toNumber();
        }
        return def;
    }

    hidden function _getBool(key as String, def as Boolean) as Boolean {
        var v = Application.Properties.getValue(key);
        if (v == null) { return def; }
        if (v instanceof Lang.Boolean) { return v as Lang.Boolean; }
        return def;
    }
}
