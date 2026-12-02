import Toybox.Lang;
import Toybox.Graphics;

// Lap: current lap versus the previous one, same four numbers in the same place.
class LapPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageLap);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, status + 4, DeviceProfile.labelFont(dc),
                    "LAP " + e.lapNumber.toString(), Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(w - m, status + 4, DeviceProfile.labelFont(dc),
                    "vs previous", Graphics.TEXT_JUSTIFY_RIGHT);

        // Two columns, current on the left and previous on the right: each cell gets
        // half the row minus a gap, and the power cell shrinks its format until it fits.
        var font = DeviceProfile.valueFont(dc);
        var gap = DeviceProfile.isCompact(dc) ? 6 : 10;
        var cellPx = (w - 2 * m - gap) / 2;

        var rows = ["TIME", "POWER avg / NP", "DISTANCE"];
        var current = [Format.duration(e.lapTime),
                       _powerCell(dc, e.lapPower, e.lapNp, cellPx, font),
                       e.lapDistanceKm.format("%.2f") + " km"];
        var previous = [Format.duration(e.prevLapTime),
                        _powerCell(dc, e.prevLapPower, e.prevLapNp, cellPx, font),
                        e.prevLapDistanceKm.format("%.2f") + " km"];

        // The rows share the space that is left above the total line, capped so the
        // layout does not stretch on a tall screen (D6).
        var top = status + (body * 16) / 100;
        var rowH = (h - m - 34 - top) / rows.size();
        var cap = (body * 24) / 100;
        if (rowH > cap) { rowH = cap; }
        if (rowH < 1) { rowH = 1; }

        for (var i = 0; i < rows.size(); i++) {
            var y = top + i * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, DeviceProfile.labelFont(dc), rows[i],
                        Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y + 12, font, current[i], Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y + 12, font, previous[i],
                        Graphics.TEXT_JUSTIFY_RIGHT);

            dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(m, y + rowH - 6, w - m, y + rowH - 6);
        }

        // The lap distance comes from the engine: odometer at the lap minus the odometer
        // at the previous lap, so it needs no Activity.Info lap field.
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, h - m - 14, DeviceProfile.labelFont(dc),
                    "total " + e.distanceKm.format("%.1f") + " km",
                    Graphics.TEXT_JUSTIFY_LEFT);
    }

    // "212 / 231 W" on wide screens, "212/231" on the compact ones: the first candidate
    // that fits half a row wins, so the two columns cannot run into each other.
    hidden function _powerCell(dc as Graphics.Dc, avg as Float, npw as Float,
                               maxPx as Number, font as Graphics.FontType) as String {
        var a = avg.format("%.0f");
        var n = npw.format("%.0f");
        var candidates = [a + " / " + n + " W", a + "/" + n + " W", a + "/" + n];
        for (var i = 0; i < candidates.size(); i++) {
            var s = candidates[i] as String;
            if (dc.getTextWidthInPixels(s, font) <= maxPx) {
                return s;
            }
        }
        return candidates[candidates.size() - 1] as String;
    }
}
