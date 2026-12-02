import Toybox.Lang;
import Toybox.Graphics;

// Ride: one big number, two secondary values, four configurable tiles.
// The body is tinted by the current zone, so the effort is read before the number is,
// and each tile has its own 30 s graph instead of one graph shared by all four
// (docs/06-ui-ux-audit.md, D1/D2/D6/D8).
class RidePage extends Page {

    function name() as String {
        return title(Rez.Strings.PageRide);
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var top = DeviceProfile.contentTop(dc, cfg.layout);
        var bigFont = DeviceProfile.bigFont(dc);

        // zone tint over the page region only: the header keeps its own ink
        dc.setColor(Palette.tint(bg, e.zone, light), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, top, w, dc.getHeight() - top);

        var metric = "power";
        if (cfg.primary >= 0 && cfg.primary < cfg.mainMetrics.size()) {
            metric = cfg.mainMetrics[cfg.primary] as String;
        }

        // cockpit: the header above already shows the big number, the two secondary
        // values and the zone, so the page is the four tiles and nothing is repeated.
        if (cfg.layout == 0) {
            _drawTiles(dc, e, cfg, fg, light);
            return;
        }

        var value = Values.text(metric, e, cfg);
        var cx = w / 2;
        var bigY = DeviceProfile.bigCenterY(dc);

        // The unit is part of the text: one table (Values) formats every value, so the
        // big number and the tiles can never disagree. A long value shrinks instead
        // of running off a compact screen.
        var font = bigFont;
        if (dc.getTextWidthInPixels(value, font) > w - 2 * DeviceProfile.margin(dc)) {
            font = Graphics.FONT_NUMBER_MEDIUM;
        }

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, bigY, font, value,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        _drawZoneChip(dc, e, light);
        _drawSecondary(dc, e, cfg, metric, fg, light);
        _drawTiles(dc, e, cfg, fg, light);
    }

    hidden function _drawZoneChip(dc as Graphics.Dc, e as Engine, light as Boolean) as Void {
        var w = dc.getWidth();
        var font = DeviceProfile.labelFont(dc);
        var label = "Z" + (e.zone + 1).toString();
        var tw = dc.getTextWidthInPixels(label, font);
        var fh = dc.getFontHeight(font);
        var x = w - DeviceProfile.margin(dc) - tw;
        var y = DeviceProfile.statusHeight(dc) + 4;

        dc.setColor(Palette.zone(e.zone), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 6, y + 2, 3, fh - 4);
        dc.setColor(Palette.foreground(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, label, Graphics.TEXT_JUSTIFY_LEFT);
    }

    hidden function _drawSecondary(dc as Graphics.Dc, e as Engine, cfg as Config,
                                   primary as String, fg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var parts = [];
        for (var i = 0; i < cfg.mainMetrics.size(); i++) {
            if (i == cfg.primary) { continue; }
            var key = cfg.mainMetrics[i] as String;
            if (key.equals(primary)) { continue; }
            parts.add(Values.text(key, e, cfg));
        }

        var y = DeviceProfile.secondaryY(dc);
        var third = w / 3;
        var font = DeviceProfile.valueFont(dc);
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < parts.size() && k < 2; k++) {
            dc.drawText(third * (k + 1), y, font, parts[k] as String,
                        Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // The value and its graph keep their own bands: the graph starts under the value,
    // it is never drawn on top of it (D1).
    hidden function _drawTiles(dc as Graphics.Dc, e as Engine, cfg as Config,
                               fg as Number, light as Boolean) as Void {
        var m = DeviceProfile.margin(dc);
        // cockpit: the tiles fill the page region under the header; full page: the
        // tiles start at the same line as before (EdgePro layout)
        var top = (cfg.layout == 0) ? DeviceProfile.contentTop(dc, cfg.layout) : DeviceProfile.tilesTop(dc);
        var tileW = DeviceProfile.tileW(dc);
        var gap = DeviceProfile.gap(dc);
        var tileH = (dc.getHeight() - m - top - gap) / 2;
        if (tileH < 0) { tileH = 0; }
        var labelFont = DeviceProfile.labelFont(dc);
        var valueFont = DeviceProfile.valueFont(dc);
        var labelH = dc.getFontHeight(labelFont);
        var valueH = dc.getFontHeight(valueFont);

        for (var i = 0; i < TILE_COUNT; i++) {
            var x = m + (i % 2) * (tileW + gap);
            var y = top + (i / 2) * (tileH + gap);

            dc.setColor(Palette.tile(light), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, tileW, tileH);

            var key = (i < cfg.tiles.size()) ? (cfg.tiles[i] as String) : "";

            dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 4, y + 2, labelFont, Values.label(key), Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + 4, y + 2 + labelH, valueFont, Values.text(key, e, cfg),
                        Graphics.TEXT_JUSTIFY_LEFT);

            var graphY = y + 2 + labelH + valueH + 2;
            var graphH = y + tileH - 4 - graphY;
            if (Values.valid(key, e)) {
                _sparkline(dc, e, i, x + 4, graphY, tileW - 8, graphH, light);
            }
        }
    }

    // Each tile draws its own ring (Engine._updateTileHist): a tile showing cadence
    // plots cadence, not power. Missing samples are gaps, never zeros, and the scale
    // is fitted to the 30 s in the ring, so a small change stays visible.
    hidden function _sparkline(dc as Graphics.Dc, e as Engine, tile as Number,
                                x as Number, y as Number, width as Number, height as Number,
                                light as Boolean) as Void {
        if (width < 6 || height < 6) { return; }
        var hist = e.tileHist(tile);
        var start = e.tileHistIdx(tile);

        var minV = 0.0;
        var maxV = 0.0;
        var seen = false;
        for (var k = 0; k < TILE_SAMPLES; k++) {
            var raw = hist[(start + k) % TILE_SAMPLES];
            if (raw == null) { continue; }
            var v = raw as Float;
            if (!seen) {
                minV = v;
                maxV = v;
                seen = true;
            } else {
                if (v < minV) { minV = v; }
                if (v > maxV) { maxV = v; }
            }
        }
        if (!seen) { return; }

        var span = maxV - minV;
        if (span < 1.0) {
            // flat data: one line in the middle beats a graph that looks broken
            dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x, y + height / 2, x + width, y + height / 2);
            return;
        }

        var stepX = (width * 1.0) / (TILE_SAMPLES - 1);
        var prevX = -1;
        var prevY = 0;

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < TILE_SAMPLES; k++) {
            var raw = hist[(start + k) % TILE_SAMPLES];
            var px = x + (stepX * k).toNumber();
            if (raw == null) {
                prevX = -1;
                continue;
            }
            var v = raw as Float;
            var py = y + height - (((v - minV) / span) * height).toNumber();
            if (py < y) { py = y; }
            if (py > y + height) { py = y + height; }
            if (prevX >= 0) {
                dc.drawLine(prevX, prevY, px, py);
            }
            prevX = px;
            prevY = py;
        }
    }

    // Formatting lives in Values: one table for every page (docs/06-ui-ux-audit.md §2).
}
