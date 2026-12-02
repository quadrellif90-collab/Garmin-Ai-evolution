import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Weather: wind relative to the direction of travel, gusts, rain chance and the next
// three hours. The data comes from Toybox.Weather, which the phone syncs before the
// ride: the data field itself has no network (docs/02-architecture.md §1).
// A device or a ride without a forecast shows "--", as the spec says for the Edge 1030.
class WeatherPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageWeather);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var m = DeviceProfile.margin(dc);
        var top = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);
        var labelFont = DeviceProfile.labelFont(dc);
        var valueFont = DeviceProfile.valueFont(dc);

        if (!e.hasWeather) {
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body / 3, DeviceProfile.bigFont(dc), "--",
                        Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body * 60 / 100, labelFont,
                        "no forecast: sync from the phone", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        // wind, relative to the heading, with the small cross
        var wind = Values.text("windSpeed", e, cfg);
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, top + 2, valueFont, "WIND " + wind, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w - m, top + 4, labelFont, Values._windRel(e.wxWindRel),
                    Graphics.TEXT_JUSTIFY_RIGHT);
        _arrow(dc, m + (w - 2 * m) / 2, top + 22, e.wxWindRel, fg);

        var rows = [
            ["TEMP", Values.text("temperature", e, cfg)],
            ["FEELS", Values.text("feels", e, cfg)],
            ["RAIN", e.wxRain.toString() + "%"],
            ["HUMIDITY", e.wxHumidity.toString() + "%"]
        ];
        var y0 = top + 34;
        var rowH = ((body - 34) * 55 / 100) / rows.size();
        if (rowH < 12) { rowH = 12; }
        for (var i = 0; i < rows.size(); i++) {
            var y = y0 + i * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, labelFont, rows[i][0], Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y, valueFont, rows[i][1], Graphics.TEXT_JUSTIFY_RIGHT);
        }

        // next three hours, temperature and rain chance
        // next six hours, temperature and rain chance, two rows of three
        var hy = y0 + rows.size() * rowH + 6;
        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(m, hy - 4, w - m, hy - 4);
        var labelH = dc.getFontHeight(labelFont);
        var cellW = (w - 2 * m) / 3;
        var hours = (e.wxHours > 6) ? 6 : e.wxHours;
        if (hours < 3) { hours = 3; }
        for (var k = 0; k < 6; k++) {
            var row = k / 3;
            var col = k % 3;
            var x = m + cellW * col;
            var y = hy + 2 + row * 32;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, labelFont, "+" + (k + 1).toString() + "h",
                        Graphics.TEXT_JUSTIFY_LEFT);
            if (k >= hours) { continue; }
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            var t = (e.wxHourTemp[k] as Float).format("%.0f") + "°";
            var r = (e.wxHourRain[k] as Number).toString() + "%";
            dc.drawText(x, y + labelH, valueFont, t + "  " + r,
                        Graphics.TEXT_JUSTIFY_LEFT);
        }
    }

    // A small cross for the wind direction, relative to the heading: the bars point
    // where the wind comes from, the label above says HEAD, CROSS or TAIL.
    hidden function _arrow(dc as Graphics.Dc, x as Number, y as Number,
                            rel as Number, fg as Number) as Void {
        var rad = rel.toFloat() * 3.14159265 / 180.0;
        var dx = (Math.sin(rad) * 10.0).toNumber();
        var dy = (Math.cos(rad) * -10.0).toNumber();
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, y, x + dx, y + dy);
        dc.drawLine(x, y, x - dx, y - dy);
        dc.drawLine(x, y, x + dy, y - dx);
        dc.drawLine(x, y, x - dy, y + dx);
    }
}
