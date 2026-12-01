import Toybox.Lang;
import Toybox.Graphics;

// Effort: the last 10 minutes of power as a colored tape, the W' balance left,
// and the current climb.
class EffortPage extends Page {

    function name() as String {
        return "Effort";
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.statusHeight(dc);
        var body = h - status;

        // --- W' balance headline ---
        var wbalKj = e.wbal / 1000.0;
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, status + 4, DeviceProfile.valueFont(dc),
                    "W' " + wbalKj.format("%.1f") + " kJ", Graphics.TEXT_JUSTIFY_LEFT);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w - m, status + 4, DeviceProfile.labelFont(dc),
                    e.wbalPct.format("%.0f") + "%", Graphics.TEXT_JUSTIFY_RIGHT);

        // W' bar
        var barY = status + dc.getFontHeight(DeviceProfile.valueFont(dc)) + 8;
        var barW = w - 2 * m;
        dc.setColor(light ? 0xD6D3D1 : 0x292524, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(m, barY, barW, 8);
        dc.setColor(e.wbalPct < 20.0 ? Palette.bad(light) : Palette.good(light),
                    Graphics.COLOR_TRANSPARENT);
        var filled = (barW * e.wbalPct / 100.0).toNumber();
        if (filled > barW) { filled = barW; }
        if (filled > 0) { dc.fillRectangle(m, barY, filled, 8); }

        // --- power tape ---
        var tapeTop = status + body * 0.20;
        var tapeH = body * 0.20;
        var cols = w - 2 * m;
        var baseline = tapeTop + tapeH;

        dc.setColor(light ? 0xD6D3D1 : 0x292524, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(m, tapeTop, cols, tapeH);

        for (var i = 0; i < cols; i++) {
            var idx = e.tapeIdx - cols + i;
            while (idx < 0) { idx += TAPE_LENGTH; }
            var raw = e.tape[idx];
            var v = (raw == null) ? 0.0 : (raw as Float);
            var barH = (v / 600.0) * tapeH;
            if (barH > tapeH) { barH = tapeH; }
            if (barH < 1.0 && v > 0.0) { barH = 1.0; }
            dc.setColor(Palette.zone(cfg.zoneOf(v, e.cpEff)), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(m + i, baseline - barH.toNumber(), 1, barH.toNumber());
        }

        // --- ETA / matches ---
        var infoY = tapeTop + tapeH + 8;
        var eta = "--";
        if (e.etaSec > 0) {
            eta = "ETA " + Format.duration(e.etaSec);
        } else if (e.wbal <= 0.0) {
            eta = "empty";
        } else {
            eta = "recovering";
        }
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, infoY, DeviceProfile.labelFont(dc), eta, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w - m, infoY, DeviceProfile.labelFont(dc),
                    e.matches.toString() + " matches", Graphics.TEXT_JUSTIFY_RIGHT);

        // --- climb card ---
        var cardY = infoY + 26;
        dc.setColor(light ? 0xE7E5E4 : 0x1C1917, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(m, cardY, w - 2 * m, h - m - cardY);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m + 6, cardY + 4, DeviceProfile.labelFont(dc),
                    e.climbActive ? "CLIMB" : "NO CLIMB", Graphics.TEXT_JUSTIFY_LEFT);

        if (e.climbActive) {
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + 6, cardY + 22, DeviceProfile.valueFont(dc),
                        "+" + e.climbGain.format("%.0f") + " m", Graphics.TEXT_JUSTIFY_LEFT);
            dc.drawText(w - m - 6, cardY + 22, DeviceProfile.valueFont(dc),
                        e.grade.format("%.1f") + "%", Graphics.TEXT_JUSTIFY_RIGHT);
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + 6, cardY + 22 + dc.getFontHeight(DeviceProfile.valueFont(dc)),
                        DeviceProfile.labelFont(dc),
                        "VAM " + e.vam.format("%.0f") + " m/h",
                        Graphics.TEXT_JUSTIFY_LEFT);
        } else {
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + 6, cardY + 22, DeviceProfile.labelFont(dc),
                        "climb starts above 3%", Graphics.TEXT_JUSTIFY_LEFT);
        }
    }
}
