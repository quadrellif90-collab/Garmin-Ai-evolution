import Toybox.Lang;
import Toybox.System;

// The values of the field, in one table (docs/01-product-spec.md §3).
// The big number, the two secondary values and the four tiles on Ride all read this,
// so a key is formatted the same way everywhere and can never drift between pages.
//
// A value the platform does not expose is not faked: valid() is false, text() is "--"
// and the tile draws no graph. That is the case for CORE temperature and for the
// Di2/AXS battery — Connect IQ gives a data field no API for either.
//
// The order of VALUE_KEYS is the order of the phone pickers in settings.xml:
// change one and the other changes with it (docs/01-product-spec.md §4).
const VALUE_KEYS = [
    "time", "moving", "distance", "speed", "avgSpeed", "maxSpeed",
    "power", "power10", "power30", "avgPower", "np", "if", "tss", "kj", "calories",
    "ascent", "descent", "grade", "vam", "altitude", "temperature",
    "hr", "avgHr", "maxHr", "hrPct", "hrZone", "pctFtp", "powerZone",
    "cadence", "avgCadence",
    "wbal", "wbalPct", "cp", "wprime", "durability",
    "cho", "fat", "carbs", "liquids", "sodium",
    "windSpeed", "windRel", "rain", "humidity", "feels",
    "gear", "gearRatio", "battery", "odometer", "clock"
];

class Values {

    // The key of a phone picker entry, "power" for id 6. Out of range -> time.
    static function keyOf(id as Number) as String {
        if (id < 0 || id >= VALUE_KEYS.size()) { return "time"; }
        return VALUE_KEYS[id] as String;
    }

    static function valid(key as String, e as Engine) as Boolean {
        if (key.equals("power") || key.equals("power10") || key.equals("power30")
            || key.equals("avgPower") || key.equals("np") || key.equals("pctFtp")
            || key.equals("powerZone") || key.equals("cp") || key.equals("wprime")
            || key.equals("wbal") || key.equals("wbalPct") || key.equals("cho")
            || key.equals("fat") || key.equals("if") || key.equals("tss")) {
            return e.hasPower;
        }
        if (key.equals("hr") || key.equals("avgHr") || key.equals("maxHr")
            || key.equals("hrPct") || key.equals("hrZone")) {
            return e.hasHr;
        }
        if (key.equals("speed") || key.equals("avgSpeed") || key.equals("maxSpeed")) {
            return e.hasSpeed;
        }
        if (key.equals("cadence") || key.equals("avgCadence")) { return e.hasCadence; }
        if (key.equals("gear") || key.equals("gearRatio")) { return e.hasGear; }
        if (key.equals("altitude") || key.equals("grade") || key.equals("vam")) {
            return e.hasAltitude;
        }
        if (key.equals("temperature") || key.equals("windSpeed") || key.equals("windRel")
            || key.equals("rain") || key.equals("humidity") || key.equals("feels")) {
            return e.hasWeather;
        }
        // time, distance, kJ, calories, ascent, durability, carbs, fluid, battery, ...
        return true;
    }

    // Numeric value for the mini graph of a tile. Call valid() first: an invalid key
    // returns 0 and must not be plotted.
    static function number(key as String, e as Engine) as Float {
        if (key.equals("time")) { return e.elapsed.toFloat(); }
        if (key.equals("moving")) { return e.movingTime.toFloat(); }
        if (key.equals("distance")) { return e.distanceKm; }
        if (key.equals("speed")) { return e.speedKmh; }
        if (key.equals("avgSpeed")) { return e.speedAvg; }
        if (key.equals("maxSpeed")) { return e.maxSpeedKmh; }
        if (key.equals("power")) { return e.powerSmooth; }
        if (key.equals("power10")) { return e.power10; }
        if (key.equals("power30")) { return e.power30; }
        if (key.equals("avgPower")) { return e.powerAvg; }
        if (key.equals("np")) { return e.np; }
        if (key.equals("if")) { return e.intensityFactor; }
        if (key.equals("tss")) { return e.tss; }
        if (key.equals("kj")) { return e.kj; }
        if (key.equals("calories")) { return e.calories.toFloat(); }
        if (key.equals("ascent")) { return e.ascent; }
        if (key.equals("descent")) { return e.descent; }
        if (key.equals("grade")) { return e.grade; }
        if (key.equals("vam")) { return e.vam; }
        if (key.equals("altitude")) { return e.altitude; }
        if (key.equals("temperature")) { return e.wxTemp; }
        if (key.equals("hr")) { return e.hr.toFloat(); }
        if (key.equals("avgHr")) { return e.hrAvg.toFloat(); }
        if (key.equals("maxHr")) { return e.maxHr.toFloat(); }
        if (key.equals("hrPct")) { return e.pctHrMax; }
        if (key.equals("hrZone")) { return (e.hrZone + 1).toFloat(); }
        if (key.equals("pctFtp")) { return e.pctFtp; }
        if (key.equals("powerZone")) { return (e.zone + 1).toFloat(); }
        if (key.equals("cadence")) { return e.cadence.toFloat(); }
        if (key.equals("avgCadence")) { return e.avgCadence.toFloat(); }
        if (key.equals("wbal")) { return e.wbal / 1000.0; }
        if (key.equals("wbalPct")) { return e.wbalPct; }
        if (key.equals("cp")) { return e.cpEff; }
        if (key.equals("wprime")) { return e.wprimeEff / 1000.0; }
        if (key.equals("durability")) { return e.durability * 100.0; }
        if (key.equals("cho")) { return e.choGh; }
        if (key.equals("fat")) { return e.fatGh; }
        if (key.equals("carbs")) { return e.choTotal; }
        if (key.equals("liquids")) { return e.liquidMlH; }
        if (key.equals("sodium")) { return e.sodiumMgH; }
        if (key.equals("windSpeed")) { return e.wxWindKmh; }
        if (key.equals("windRel")) { return e.wxWindRel.toFloat(); }
        if (key.equals("rain")) { return e.wxRain.toFloat(); }
        if (key.equals("humidity")) { return e.wxHumidity.toFloat(); }
        if (key.equals("feels")) { return e.wxFeels; }
        if (key.equals("gear")) { return e.gearRear.toFloat(); }
        if (key.equals("gearRatio")) {
            if (e.gearFrontTeeth > 0 && e.gearRearTeeth > 0) {
                return e.gearFrontTeeth.toFloat() / e.gearRearTeeth.toFloat();
            }
            return 0.0;
        }
        if (key.equals("battery")) { return System.getSystemStats().battery.toFloat(); }
        if (key.equals("odometer")) { return e.distanceKm; }
        if (key.equals("clock")) {
            var c = System.getClockTime();
            return c.hour.toFloat() + c.min.toFloat() / 60.0;
        }
        return 0.0;
    }

    // The text of a value, unit included, exactly as a tile shows it.
    static function text(key as String, e as Engine, cfg as Config) as String {
        if (!Values.valid(key, e)) { return "--"; }
        if (key.equals("time")) { return Format.duration(e.elapsed); }
        if (key.equals("moving")) { return Format.duration(e.movingTime); }
        if (key.equals("distance")) { return e.distanceKm.format("%.1f") + " km"; }
        if (key.equals("speed")) { return e.speedKmh.format("%.1f") + " km/h"; }
        if (key.equals("avgSpeed")) { return e.speedAvg.format("%.1f") + " km/h"; }
        if (key.equals("maxSpeed")) { return e.maxSpeedKmh.format("%.1f") + " km/h"; }
        if (key.equals("power")) { return e.powerSmooth.format("%.0f") + " W"; }
        if (key.equals("power10")) { return e.power10.format("%.0f") + " W"; }
        if (key.equals("power30")) { return e.power30.format("%.0f") + " W"; }
        if (key.equals("avgPower")) { return e.powerAvg.format("%.0f") + " W"; }
        if (key.equals("np")) { return e.np.format("%.0f") + " W"; }
        if (key.equals("if")) { return e.intensityFactor.format("%.2f"); }
        if (key.equals("tss")) { return e.tss.format("%.0f"); }
        if (key.equals("kj")) { return Format.kilojoule(e.kj); }
        if (key.equals("calories")) { return e.calories.toString() + " kcal"; }
        if (key.equals("ascent")) { return e.ascent.format("%.0f") + " m"; }
        if (key.equals("descent")) { return e.descent.format("%.0f") + " m"; }
        if (key.equals("grade")) { return e.grade.format("%.1f") + "%"; }
        if (key.equals("vam")) { return e.vam.format("%.0f") + " m/h"; }
        if (key.equals("altitude")) { return e.altitude.format("%.0f") + " m"; }
        if (key.equals("temperature")) { return Values._temp(e.wxTemp, cfg); }
        if (key.equals("hr")) { return e.hr.toString() + " bpm"; }
        if (key.equals("avgHr")) { return e.hrAvg.toString() + " bpm"; }
        if (key.equals("maxHr")) { return e.maxHr.toString() + " bpm"; }
        if (key.equals("hrPct")) { return e.pctHrMax.format("%.0f") + "%"; }
        if (key.equals("hrZone")) { return "Z" + (e.hrZone + 1).toString(); }
        if (key.equals("pctFtp")) { return e.pctFtp.format("%.0f") + "%"; }
        if (key.equals("powerZone")) { return "Z" + (e.zone + 1).toString(); }
        if (key.equals("cadence")) { return e.cadence.toString() + " rpm"; }
        if (key.equals("avgCadence")) { return e.avgCadence.toString() + " rpm"; }
        if (key.equals("wbal")) { return (e.wbal / 1000.0).format("%.1f") + " kJ"; }
        if (key.equals("wbalPct")) { return e.wbalPct.format("%.0f") + "%"; }
        if (key.equals("cp")) { return e.cpEff.format("%.0f") + " W"; }
        if (key.equals("wprime")) { return (e.wprimeEff / 1000.0).format("%.1f") + " kJ"; }
        if (key.equals("durability")) { return (e.durability * 100.0).format("%.0f") + "%"; }
        if (key.equals("cho")) { return e.choGh.format("%.0f") + " g/h"; }
        if (key.equals("fat")) { return e.fatGh.format("%.0f") + " g/h"; }
        if (key.equals("carbs")) { return e.choTotal.format("%.0f") + " g"; }
        if (key.equals("liquids")) { return e.liquidMlH.format("%.0f") + " ml/h"; }
        if (key.equals("sodium")) { return e.sodiumMgH.format("%.0f") + " mg/h"; }
        if (key.equals("windSpeed")) { return Values._wind(e.wxWindKmh, cfg); }
        if (key.equals("windRel")) { return Values._windRel(e.wxWindRel); }
        if (key.equals("rain")) { return e.wxRain.toString() + "%"; }
        if (key.equals("humidity")) { return e.wxHumidity.toString() + "%"; }
        if (key.equals("feels")) { return Values._temp(e.wxFeels, cfg); }
        if (key.equals("gear")) { return Values._gear(e, cfg); }
        if (key.equals("gearRatio")) {
            if (e.gearFrontTeeth > 0 && e.gearRearTeeth > 0) {
                return (e.gearFrontTeeth.toFloat() / e.gearRearTeeth.toFloat()).format("%.2f");
            }
            return "--";
        }
        if (key.equals("battery")) {
            return System.getSystemStats().battery.format("%.0f") + "%";
        }
        if (key.equals("odometer")) { return e.distanceKm.format("%.1f") + " km"; }
        if (key.equals("clock")) {
            var c = System.getClockTime();
            return Format.pad2(c.hour) + ":" + Format.pad2(c.min);
        }
        return "--";
    }

    static function label(key as String) as String {
        if (key.equals("avgSpeed")) { return "AVG SPD"; }
        if (key.equals("maxSpeed")) { return "MAX SPD"; }
        if (key.equals("avgPower")) { return "AVG PWR"; }
        if (key.equals("power10")) { return "PWR 10s"; }
        if (key.equals("power30")) { return "PWR 30s"; }
        if (key.equals("kj")) { return "WORK"; }
        if (key.equals("if")) { return "IF"; }
        if (key.equals("hrPct")) { return "%HR MAX"; }
        if (key.equals("hrZone")) { return "HR ZONE"; }
        if (key.equals("pctFtp")) { return "%CP"; }
        if (key.equals("powerZone")) { return "PWR ZONE"; }
        if (key.equals("wbal")) { return "W' BAL"; }
        if (key.equals("wbalPct")) { return "W' %"; }
        if (key.equals("cho")) { return "CARBS/H"; }
        if (key.equals("fat")) { return "FAT/H"; }
        if (key.equals("carbs")) { return "CARBS"; }
        if (key.equals("liquids")) { return "FLUID/H"; }
        if (key.equals("sodium")) { return "SODIUM/H"; }
        if (key.equals("windSpeed")) { return "WIND"; }
        if (key.equals("windRel")) { return "WIND REL"; }
        if (key.equals("feels")) { return "FEELS"; }
        if (key.equals("gear")) { return "GEAR"; }
        if (key.equals("gearRatio")) { return "RATIO"; }
        if (key.equals("battery")) { return "BATTERY"; }
        if (key.equals("odometer")) { return "ODO"; }
        if (key.equals("avgHr")) { return "AVG HR"; }
        if (key.equals("maxHr")) { return "MAX HR"; }
        if (key.equals("avgCadence")) { return "AVG CAD"; }
        if (key.equals("durability")) { return "DURAB"; }
        return key.toUpper();
    }

    // --- small formatters -----------------------------------------------------
    // The unit of each measure is a setting, not a constant: temperature C/F, wind
    // km/h, mph or m/s, gear as teeth / gear number / cog (docs/01-product-spec.md §4).

    static function _temp(celsius as Float, cfg as Config) as String {
        if (cfg.tempUnit == 1) { return (celsius * 9.0 / 5.0 + 32.0).format("%.0f") + " F"; }
        return celsius.format("%.0f") + " C";
    }

    static function _wind(kmh as Float, cfg as Config) as String {
        if (cfg.windUnit == 1) { return (kmh * 0.621371).format("%.0f") + " mph"; }
        if (cfg.windUnit == 2) { return (kmh / 3.6).format("%.1f") + " m/s"; }
        return kmh.format("%.0f") + " km/h";
    }

    // 0 = wind from straight ahead. Symmetric: 350 degrees is as much a headwind as 10.
    static function _windRel(deg as Number) as String {
        var d = deg;
        if (d > 180) { d = 360 - d; }
        if (d < 45) { return "HEAD " + deg.toString(); }
        if (d < 135) { return "CROSS " + deg.toString(); }
        return "TAIL " + deg.toString();
    }

    static function _gear(e as Engine, cfg as Config) as String {
        if (!e.hasGear) { return "--"; }
        if (cfg.gearFormat == 1) {
            var n = (e.gearFront - 1) * e.gearRearMax + e.gearRear;
            return n.toString();
        }
        if (cfg.gearFormat == 2) {
            return e.gearFront.toString() + "/" + e.gearRear.toString();
        }
        if (e.gearFrontTeeth > 0 && e.gearRearTeeth > 0) {
            return e.gearFrontTeeth.toString() + ":" + e.gearRearTeeth.toString();
        }
        return e.gearFront.toString() + "/" + e.gearRear.toString();
    }
}
