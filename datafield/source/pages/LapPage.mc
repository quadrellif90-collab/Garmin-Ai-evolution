import Toybox.Lang;
import Toybox.Graphics;

// Lap: current lap versus the previous one, same four numbers in the same place.
class LapPage extends Page {

    function name() as String {
        return "Lap";
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.statusHeight(dc);
        var body = h - status;

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, status + 4, DeviceProfile.labelFont(dc),
                    "LAP " + e.lapNumber.toString(), Graphics.TEXT_JUSTIFY_LEFT);
        dc.drawText(w - m, status + 4, DeviceProfile.labelFont(dc),
                    "vs previous", Graphics.TEXT_JUSTIFY_RIGHT);

        var rows = ["TIME", "POWER avg / NP", "DISTANCE"];
        var current = [Format.duration(e.lapTime),
                       e.lapPower.format("%.0f") + " / " + e.lapNp.format("%.0f") + " W",
                       e.lapDistanceKm.format("%.2f") + " km"];
        var previous = [Format.duration(e.prevLapTime),
                        e.prevLapPower.format("%.0f") + " / " + e.prevLapNp.format("%.0f") + " W",
                        e.prevLapDistanceKm.format("%.2f") + " km"];

        var top = status + body * 0.16;
        var rowH = body * 0.18;

        for (var i = 0; i < rows.size(); i++) {
            var y = top + i * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, DeviceProfile.labelFont(dc), rows[i],
                        Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y + 12, DeviceProfile.valueFont(dc), current[i],
                        Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y + 12, DeviceProfile.valueFont(dc), previous[i],
                        Graphics.TEXT_JUSTIFY_RIGHT);

            dc.setColor(light ? 0xD6D3D1 : 0x292524, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(m, y + rowH - 6, w - m, y + rowH - 6);
        }

        // The lap distance comes from the engine: odometer at the lap minus the odometer
        // at the previous lap, so it needs no Activity.Info lap field.
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, h - m - 14, DeviceProfile.labelFont(dc),
                    "total " + e.distanceKm.format("%.1f") + " km",
                    Graphics.TEXT_JUSTIFY_LEFT);
    }
}
