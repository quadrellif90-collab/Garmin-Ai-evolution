import Toybox.Lang;
import Toybox.Graphics;

// Effort: the last 10 minutes of power as a colored tape, the W' balance left,
// and the current climb.
class EffortPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageEffort);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);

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
        var wbalBarH = DeviceProfile.isCompact(dc) ? 6 : 8;
        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(m, barY, barW, wbalBarH);
        dc.setColor(e.wbalPct < 20.0 ? Palette.bad(light) : Palette.good(light),
                    Graphics.COLOR_TRANSPARENT);
        var filled = (barW * e.wbalPct / 100.0).toNumber();
        if (filled > barW) { filled = barW; }
        if (filled > 0) { dc.fillRectangle(m, barY, filled, wbalBarH); }

        // --- power tape ---
        var tapeTop = status + (body * 20) / 100;
        var tapeH = (body * 18) / 100;
        var cols = w - 2 * m;
        var baseline = tapeTop + tapeH;

        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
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
        dc.setColor(Palette.tile(light), Graphics.COLOR_TRANSPARENT);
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

            // climb profile: the altitude samples the engine took during this climb,
            // drawn as they are (docs/03-science.md §10). No sample, no point.
            var profTop = cardY + 22 + dc.getFontHeight(DeviceProfile.valueFont(dc))
                          + dc.getFontHeight(DeviceProfile.labelFont(dc)) + 6;
            var profH = h - m - 4 - profTop;
            if (profH >= 12 && e.climbProfileN > 1) {
                var span = e.climbProfileMax - e.climbProfileMin;
                var prevX = -1;
                var prevY = 0;
                var stepX = ((w - 2 * m - 12) * 1.0) / (PROFILE_POINTS - 1);
                dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
                for (var k = 0; k < e.climbProfileN; k++) {
                    var idx = e.climbProfileIdx - e.climbProfileN + k;
                    while (idx < 0) { idx += PROFILE_POINTS; }
                    var alt = e.climbProfile[idx] as Float;
                    var px = m + 6 + (stepX * k).toNumber();
                    var py = profTop + profH;
                    if (span > 1.0) {
                        py = profTop + profH - (((alt - e.climbProfileMin) / span) * profH).toNumber();
                    }
                    if (py < profTop) { py = profTop; }
                    if (py > profTop + profH) { py = profTop + profH; }
                    if (prevX >= 0) { dc.drawLine(prevX, prevY, px, py); }
                    prevX = px;
                    prevY = py;
                }
            }
        } else {
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + 6, cardY + 22, DeviceProfile.labelFont(dc),
                        "climb starts above 3%", Graphics.TEXT_JUSTIFY_LEFT);
        }
    }
}
