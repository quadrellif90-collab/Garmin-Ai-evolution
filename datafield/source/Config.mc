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

    // heart rate ceiling: the platform gives a data field no API for the max HR
    var hrMax as Number = 190;

    // display: "auto" (sunrise/sunset), "dark" or "light"
    var theme as String = "auto";
    var lightTheme as Boolean = false;
    // 0 = cockpit: the values stay on top and the page turns below (our own layout),
    // 1 = full page: the page takes the whole screen, as EdgePro does
    var layout as Number = 0;
    var tempUnit as Number = 0;      // 0 = C, 1 = F
    var windUnit as Number = 0;      // 0 = km/h, 1 = mph, 2 = m/s
    var gearFormat as Number = 0;    // 0 = teeth 50:14, 1 = gear number, 2 = cog 4/12

    // pages
    var pageEnabled as Dictionary = {};
    var tiles as Array = ["time", "distance", "kj", "cadence"];

    // body
    var carbTargetGh as Number = 90;
    var eatReminderKj as Number = 300;
    var bottleMl as Number = 750;

    // workout: a data field cannot read the device workout, so the interval is manual
    var wTarget as Float = 0.0;
    var wStepSec as Number = 300;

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
        hrMax = _getInt("hrMax", 190);

        // A list setting stores a number: 0 = auto (sun), 1 = dark, 2 = light.
        var themeId = _getInt("theme", 0);
        theme = _themeName(themeId);
        lightTheme = (themeId == 2);

        tempUnit = _getInt("tempUnit", 0);
        windUnit = _getInt("windUnit", 0);
        gearFormat = _getInt("gearFormat", 0);
        layout = _getInt("layout", 0);

        pageEnabled = {
            :ride     => _getBool("pageRide", true),
            :effort   => _getBool("pageEffort", true),
            :weather  => _getBool("pageWeather", true),
            :lap      => _getBool("pageLap", true),
            :analysis => _getBool("pageAnalysis", true),
            :body     => _getBool("pageBody", true),
            :workout  => _getBool("pageWorkout", true),
            :bike     => _getBool("pageBike", true)
        };

        // The tiles are list settings with an id: the id is the index in VALUE_KEYS,
        // so phone and device use the same 50+ values in the same order.
        var ids = [
            _getInt("tile1", 0),
            _getInt("tile2", 2),
            _getInt("tile3", 13),
            _getInt("tile4", 28)
        ];
        tiles = [];
        for (var i = 0; i < ids.size(); i++) {
            tiles.add(Values.keyOf(ids[i] as Number));
        }

        carbTargetGh = _getInt("carbTargetGh", 90);
        eatReminderKj = _getInt("eatReminderKj", 300);
        bottleMl = _getInt("bottleMl", 750);

        wTarget = _getFloat("wTarget", 0.0);
        wStepSec = _getInt("wStepSec", 300);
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
