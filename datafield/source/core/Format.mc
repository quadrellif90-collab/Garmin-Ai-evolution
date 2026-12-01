using Toybox.Lang;

class Format {

    static function duration(seconds as Number) as String {
        if (seconds < 0) { seconds = 0; }
        var h = seconds / 3600;
        var m = (seconds % 3600) / 60;
        var s = seconds % 60;
        if (h > 0) {
            return h.toString() + ":" + pad2(m) + ":" + pad2(s);
        }
        return m.toString() + ":" + pad2(s);
    }

    static function pad2(n as Number) as String {
        return (n < 10) ? ("0" + n.toString()) : n.toString();
    }

    // 0 -> "--", so a missing sensor never looks like a real zero.
    static function watts(value as Float, valid as Boolean) as String {
        if (!valid) { return "--"; }
        return value.format("%.0f") + " W";
    }

    static function kmh(value as Float, valid as Boolean) as String {
        if (!valid) { return "--"; }
        return value.format("%.1f");
    }

    static function bpm(value as Number, valid as Boolean) as String {
        if (!valid) { return "--"; }
        return value.toString();
    }

    static function oneDecimal(value as Float) as String {
        return value.format("%.1f");
    }

    static function kilojoule(value as Float) as String {
        return value.format("%.0f") + " kJ";
    }
}
