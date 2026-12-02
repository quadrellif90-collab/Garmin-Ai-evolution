import Toybox.Graphics;
import Toybox.Lang;

// Bike: gear, ratio, cross-chain warning and the battery. Activity.Info exposes the
// Di2 / AXS / eTap indices and teeth, so the page is real; without a paired system
// it says "--". The battery of the derailleur itself is not exposed: "--".
class BikePage extends Page {

    function name() as String {
        return title(Rez.Strings.PageBike);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var m = DeviceProfile.margin(dc);
        var top = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);
        var labelFont = DeviceProfile.labelFont(dc);
        var valueFont = DeviceProfile.valueFont(dc);

        if (!e.hasGear) {
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body / 3, DeviceProfile.bigFont(dc), "--",
                        Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, top + body * 60 / 100, labelFont,
                        "no Di2 / AXS / eTap", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        // gear, big, in the format chosen in the settings
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, top + (body * 26) / 100, DeviceProfile.bigFont(dc),
                    Values.text("gear", e, cfg),
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // cross-chain: the largest ring with the largest cog, or the smallest with the
        // smallest. The indices come from the derailleur, not from a guess on the teeth.
        var cross = (e.gearFront == e.gearFrontMax && e.gearRear == e.gearRearMax);
        var small = (e.gearFront == 1 && e.gearRear == 1);
        var chain = "OK";
        if (cross) { chain = "CROSS-CHAIN"; }
        if (small) { chain = "CROSS-CHAIN"; }

        var rows = [
            ["RATIO", Values.text("gearRatio", e, cfg)],
            ["FRONT", e.gearFront.toString() + "/" + e.gearFrontMax.toString()],
            ["REAR", e.gearRear.toString() + "/" + e.gearRearMax.toString()],
            ["TEETH", e.gearFrontTeeth.toString() + ":" + e.gearRearTeeth.toString()],
            ["CHAIN", chain]
        ];

        // one line per row, label on the left and value on the right, so five rows fit
        // in the page region under the header (docs/06-ui-ux-audit.md, D6).
        var y0 = top + (body * 52) / 100;
        var rowH = (body * 44) / 100 / rows.size();
        for (var i = 0; i < rows.size(); i++) {
            var y = y0 + i * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, labelFont, rows[i][0], Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(chain.equals("OK") ? fg : Palette.warn(light),
                        Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y, valueFont, rows[i][1], Graphics.TEXT_JUSTIFY_RIGHT);
        }
    }
}
