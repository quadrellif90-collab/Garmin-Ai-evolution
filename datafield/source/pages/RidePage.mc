import Toybox.Lang;
import Toybox.Graphics;

// Ride: one big number, two secondary values, four configurable tiles.
// The whole screen is tinted by the current zone so the effort is visible before it is read.
class RidePage extends Page {

    function name() as String {
        return "Ride";
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.statusHeight(dc);
        var body = h - status;

        // zone bar on the left edge
        dc.setColor(Palette.zone(e.zone), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, status, 6, body);

        // big number
        var metric = "power";
        if (cfg.primary >= 0 && cfg.primary < cfg.mainMetrics.size()) {
            metric = cfg.mainMetrics[cfg.primary] as String;
        }

        var value = "--";
        var unit = "";
        if (metric.equals("power")) {
            if (e.hasPower) { value = e.powerSmooth.format("%.0f"); }
            unit = "W";
        } else if (metric.equals("speed")) {
            value = e.speedKmh.format("%.1f");
            unit = "km/h";
        } else {
            if (e.hasHr) { value = e.hr.toString(); }
            unit = "bpm";
        }

        var cx = w / 2 + 3;
        var bigY = status + body * 0.06;

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, bigY, DeviceProfile.bigFont(dc), value,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, status + body * 0.30, DeviceProfile.labelFont(dc), unit,
                    Graphics.TEXT_JUSTIFY_CENTER);

        // the other two metrics, small
        _drawSecondary(dc, e, cfg, metric, fg, light, status, body);

        // four tiles
        _drawTiles(dc, e, cfg, fg, light, status, body, m);
    }

    hidden function _drawSecondary(dc as Graphics.Dc, e as Engine, cfg as Config,
                                  primary as String, fg as Number, light as Boolean,
                                  status as Number, body as Number) as Void {
        var w = dc.getWidth();
        var y = status + body * 0.37;
        var parts = [];
        for (var i = 0; i < cfg.mainMetrics.size(); i++) {
            if (i == cfg.primary) { continue; }
            var key = cfg.mainMetrics[i] as String;
            if (key.equals(primary)) { continue; }
            if (key.equals("power")) {
                parts.add(e.hasPower ? (e.powerSmooth.format("%.0f") + " W") : "-- W");
            } else if (key.equals("speed")) {
                parts.add(e.speedKmh.format("%.1f") + " km/h");
            } else if (key.equals("hr")) {
                parts.add(e.hasHr ? (e.hr.toString() + " bpm") : "-- bpm");
            }
        }

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        var third = w / 3;
        for (var k = 0; k < parts.size() && k < 2; k++) {
            dc.drawText(third * (k + 1), y, DeviceProfile.valueFont(dc),
                        (parts[k] as String), Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    hidden function _drawTiles(dc as Graphics.Dc, e as Engine, cfg as Config,
                               fg as Number, light as Boolean,
                               status as Number, body as Number, m as Number) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var top = (status + body * 0.45).toNumber();
        var tileH = ((h - m - top) / 2 - 6).toNumber();
        var tileW = (w - 3 * m) / 2;

        for (var i = 0; i < 4; i++) {
            var label = (i < cfg.tiles.size()) ? (cfg.tiles[i] as String) : "--";
            var x = m + (i % 2) * (tileW + m);
            var y = top + (i / 2) * (tileH + 12);

            // tile background: slightly lighter than page background
            dc.setColor(light ? 0xE7E5E4 : 0x1C1917, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, tileW, tileH);

            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 4, y + 2, DeviceProfile.labelFont(dc), _label(label),
                        Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 4, y + 14, DeviceProfile.valueFont(dc), _value(label, e),
                        Graphics.TEXT_JUSTIFY_LEFT);

            _sparkline(dc, e, x + 4, y + 14, tileW - 8, tileH - 18, light);
        }
    }

    // v1 uses the same power history for every tile; tile-specific histories are an M1 refinement.
    hidden function _sparkline(dc as Graphics.Dc, e as Engine, x as Number, y as Number,
                               width as Number, height as Number, light as Boolean) as Void {
        if (width < 8 || height < 8) { return; }
        var n = 30;
        var baseY = y + height;
        var maxV = 400.0;
        var prevX = -1;
        var prevY = 0;

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < n; k++) {
            var idx = e.tapeIdx - n + k;
            while (idx < 0) { idx += TAPE_LENGTH; }
            var raw = e.tape[idx];
            var v = (raw == null) ? 0.0 : (raw as Float);
            var px = x + (width * k) / (n - 1);
            var py = baseY - (v / maxV) * height;
            if (py < y) { py = y; }
            if (prevX >= 0) {
                dc.drawLine(prevX, prevY, px, py);
            }
            prevX = px;
            prevY = py;
        }
    }

    hidden function _label(key as String) as String {
        if (key.equals("kj") || key.equals("work")) { return "WORK"; }
        return key.toUpper();
    }

    hidden function _value(key as String, e as Engine) as String {
        if (key.equals("time")) { return Format.duration(e.elapsed); }
        if (key.equals("distance")) { return e.distanceKm.format("%.1f") + " km"; }
        if (key.equals("kj") || key.equals("work")) { return Format.kilojoule(e.kj); }
        if (key.equals("cadence")) { return e.cadence.toString() + " rpm"; }
        if (key.equals("power")) { return Format.watts(e.powerSmooth, e.hasPower); }
        if (key.equals("speed")) { return e.speedKmh.format("%.1f"); }
        if (key.equals("hr")) { return Format.bpm(e.hr, e.hasHr); }
        if (key.equals("np")) { return e.np.format("%.0f") + " W"; }
        if (key.equals("tss")) { return e.tss.format("%.0f"); }
        if (key.equals("ascent")) { return e.ascent.format("%.0f") + " m"; }
        if (key.equals("grade")) { return e.grade.format("%.1f") + "%"; }
        if (key.equals("vam")) { return e.vam.format("%.0f"); }
        if (key.equals("wbal")) { return (e.wbal / 1000.0).format("%.1f") + " kJ"; }
        if (key.equals("cho")) { return e.choGh.format("%.0f") + " g/h"; }
        if (key.equals("fat")) { return e.fatGh.format("%.0f") + " g/h"; }
        if (key.equals("avgSpeed")) { return e.speedAvg.format("%.1f"); }
        if (key.equals("avgHr")) { return Format.bpm(e.hrAvg, e.hasHr); }
        if (key.equals("durability")) { return (e.durability * 100.0).format("%.0f") + "%"; }
        return "--";
    }
}
