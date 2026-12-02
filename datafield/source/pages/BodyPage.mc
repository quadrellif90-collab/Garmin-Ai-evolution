import Toybox.Graphics;
import Toybox.Lang;

// Body: what the ride burns and what to put back — carbs and fat per hour from the
// power (Frayn, docs/03-science.md §4), the totals, the eat reminder in kJ, the drink
// plan in minutes and the bottle count. A data field has no API for the CORE body
// temperature, so that value stays "--" instead of being invented.
class BodyPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageBody);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);
        var labelFont = DeviceProfile.labelFont(dc);
        var valueFont = DeviceProfile.valueFont(dc);

        var eat = e.eatInKj.format("%.0f") + " kJ";
        if (e.eatFlash > 0) { eat = "EAT NOW"; }

        var rows = [
            ["CARBS", e.choGh.format("%.0f") + " g/h"],
            ["FAT", e.fatGh.format("%.0f") + " g/h"],
            ["EATEN", e.choTotal.format("%.0f") + " g"],
            ["DRINK", e.drinkInMin.toString() + " min"],
            ["BOTTLES", e.bottles.toString()],
            ["EAT IN", eat],
            ["TARGET", cfg.carbTargetGh.toString() + " g/h"]
        ];

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, status + 4, labelFont, "CORE -- (no sensor API)",
                    Graphics.TEXT_JUSTIFY_LEFT);

        var top = status + 22;
        var rowH = (body - 22) / rows.size();
        for (var i = 0; i < rows.size(); i++) {
            var y = top + i * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, labelFont, rows[i][0], Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y, valueFont, rows[i][1], Graphics.TEXT_JUSTIFY_RIGHT);
            if (i < rows.size() - 1) {
                dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
                dc.drawLine(m, y + rowH - 4, w - m, y + rowH - 4);
            }
        }
    }
}
