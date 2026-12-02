import Toybox.Lang;
import Toybox.Graphics;

// Analysis: where the ride has been spent, what the best efforts are, and how durable
// the power is late in the ride.
class AnalysisPage extends Page {

    function name() as String {
        return title(Rez.Strings.PageAnalysis);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.contentTop(dc, cfg.layout);
        var body = DeviceProfile.contentH(dc, cfg.layout);

        // --- time in zones, left column ---
        var maxSeconds = 1;
        for (var i = 0; i < 7; i++) {
            if (e.zoneSeconds[i] > maxSeconds) { maxSeconds = e.zoneSeconds[i]; }
        }

        var top = status + 6;
        var rowH = (body * 0.42) / 7;
        var barW = w * 0.46;

        for (var z = 0; z < 7; z++) {
            var y = top + z * rowH;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, DeviceProfile.labelFont(dc), "Z" + (z + 1).toString(),
                        Graphics.TEXT_JUSTIFY_LEFT);

            var seconds = e.zoneSeconds[z];
            var width = ((barW * seconds.toFloat()) / maxSeconds.toFloat()).toNumber();
            if (width < 1 && seconds > 0) { width = 1; }

            dc.setColor(Palette.zone(z), Graphics.COLOR_TRANSPARENT);
            if (width > 0) {
                dc.fillRectangle(m + 22, y + 2, width, rowH - 4);
            }

            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + 22 + width + 4, y, DeviceProfile.labelFont(dc),
                        Format.duration(seconds), Graphics.TEXT_JUSTIFY_LEFT);
        }

        // --- best efforts ---
        var colX = w * 0.60;
        var bestY = top;
        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(colX, bestY, DeviceProfile.labelFont(dc), "BEST",
                    Graphics.TEXT_JUSTIFY_LEFT);

        // 2 / 5 / 20 min are the same points the CP / W' fit uses (Engine._updateProfile),
        // so the estimate is visible on screen.
        var labels = ["5s", "2m", "5m", "20m"];
        var values = [e.best5, e.best120, e.best300, e.best1200];
        for (var k = 0; k < 4; k++) {
            var y = bestY + 16 + k * 18;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(colX, y, DeviceProfile.labelFont(dc), labels[k],
                        Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y, DeviceProfile.labelFont(dc),
                        (values[k] as Float).format("%.0f"), Graphics.TEXT_JUSTIFY_RIGHT);
        }

        // --- CP / W' estimate ---
        // The 2 / 5 / 20 min points above produce these two numbers (Engine._updateProfile),
        // so the result of the fit is readable, not just the points that feed it.
        // The suffix says where each number comes from, so a value typed in the settings is
        // never mistaken for the estimate: man = settings, auto = fitted on board, def = fallback.
        var fitY = bestY + 16 + 4 * 18 + 6;
        var fitItems = [
            ["CP " + e.cpSource(), e.cpEff.format("%.0f") + " W"],
            ["W' " + e.wprimeSource(), Format.kilojoule(e.wprimeEff)]
        ];
        for (var f = 0; f < fitItems.size(); f++) {
            var fy = fitY + f * 16;
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(colX, fy, DeviceProfile.labelFont(dc), fitItems[f][0],
                        Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, fy, DeviceProfile.labelFont(dc),
                        fitItems[f][1], Graphics.TEXT_JUSTIFY_RIGHT);
        }

        // --- totals ---
        var totY = top + (body * 50) / 100;
        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(m, totY - 8, w - m, totY - 8);

        var items = [
            ["NP", e.np.format("%.0f") + " W"],
            ["TSS", e.tss.format("%.0f")],
            ["WORK", Format.kilojoule(e.kj)],
            ["ASCENT", e.ascent.format("%.0f") + " m"],
            ["DURABILITY", (e.durability * 100.0).format("%.0f") + "%"]
        ];

        // Last resort on the compact screens: a line that would overlap the bottom
        // edge is dropped instead of being drawn on top of the one above (D12).
        var valueFont = DeviceProfile.valueFont(dc);
        var lineH = (h - m - totY) / items.size();
        var fontH = dc.getFontHeight(valueFont);
        for (var i = 0; i < items.size(); i++) {
            var y = totY + i * lineH;
            if (y + fontH > h - m) { continue; }
            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m, y, DeviceProfile.labelFont(dc), items[i][0],
                        Graphics.TEXT_JUSTIFY_LEFT);
            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w - m, y, valueFont, items[i][1],
                        Graphics.TEXT_JUSTIFY_RIGHT);
        }
    }
}
