import Toybox.Lang;
import Toybox.Activity;
import Toybox.Graphics;
import Toybox.System;
import Toybox.WatchUi;

// The data field. It owns the pages, the tap zones and the theme.
// Activity.Info has no lap field: laps arrive through DataField.onTimerLap().
class AiEvolutionView extends WatchUi.DataField {

    hidden var _cfg as Config;
    hidden var _engine as Engine;
    hidden var _pages as Array = [];
    hidden var _page as Number = 0;
    hidden var _w as Number = 282;
    hidden var _h as Number = 470;
    hidden var _statusH as Number = 30;

    // What the auto pages were built with: when the ride gains or loses a forecast,
    // a paired drivetrain or a target, the page list is built again.
    hidden var _hasWeather as Boolean = false;
    hidden var _hasGear as Boolean = false;
    hidden var _hasWorkout as Boolean = false;

    function initialize() {
        DataField.initialize();
        _cfg = new Config();
        _engine = new Engine(_cfg);
        _buildPages();
    }

    function reloadConfig() as Void {
        _cfg.load();
        _buildPages();
        WatchUi.requestUpdate();
    }

    // On-device settings can change while the field is on screen; re-read them here.
    function onShow() as Void {
        _cfg.load();
        _buildPages();
    }

    hidden function _buildPages() as Void {
        _pages = [];
        if (_cfg.pageEnabled[:ride])     { _pages.add(new RidePage()); }
        if (_cfg.pageEnabled[:effort])   { _pages.add(new EffortPage()); }
        // Weather, Bike and Workout are auto pages, as EdgePro: they appear only when
        // the ride has the data (forecast synced, Di2/AXS paired, a target set), and
        // step aside when it is missing, so no page ever shows a dead "--".
        if (_cfg.pageEnabled[:weather] && _engine.hasWeather) {
            _pages.add(new WeatherPage());
            _hasWeather = true;
        } else {
            _hasWeather = false;
        }
        if (_cfg.pageEnabled[:lap])      { _pages.add(new LapPage()); }
        if (_cfg.pageEnabled[:analysis]) { _pages.add(new AnalysisPage()); }
        if (_cfg.pageEnabled[:body])     { _pages.add(new BodyPage()); }
        if (_cfg.pageEnabled[:workout] && _cfg.wTarget > 0.0) {
            _pages.add(new WorkoutPage());
            _hasWorkout = true;
        } else {
            _hasWorkout = false;
        }
        if (_cfg.pageEnabled[:bike] && _engine.hasGear) {
            _pages.add(new BikePage());
            _hasGear = true;
        } else {
            _hasGear = false;
        }

        if (_pages.size() == 0) {
            _pages.add(new RidePage());
        }
        if (_page >= _pages.size()) {
            _page = 0;
        }
    }

    // Called once per second with the current activity snapshot.
    function compute(info as Activity.Info) as Void {
        _engine.update(info);
    }

    // Called by the device after a lap has been written to the FIT file.
    function onTimerLap() as Void {
        _engine.onLap();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        _w = dc.getWidth();
        _h = dc.getHeight();
        _statusH = DeviceProfile.statusHeight(dc);

        // auto pages: a forecast that arrives, a drivetrain that pairs or a target that
        // is set adds its page; a lost one removes it. Nothing to draw, only a check.
        if (_engine.hasWeather != _hasWeather
            || _engine.hasGear != _hasGear
            || (_cfg.wTarget > 0.0) != _hasWorkout) {
            _buildPages();
        }

        // "auto" follows the sun (sunrise/sunset from the GPS position, Engine),
        // "dark" and "light" are fixed. A manual tap on the status bar wins for the
        // rest of the ride and is kept in the settings.
        var light = _cfg.lightTheme;
        if (_cfg.theme.equals("auto")) {
            light = _engine.daylight;
        }
        var bg = Palette.background(light);
        var fg = Palette.foreground(light);

        dc.setColor(bg, bg);
        dc.clear();

        _drawStatus(dc, fg, light);

        // cockpit: the effort stays on top while the page turns below it
        if (_cfg.layout == 0) {
            _drawHeader(dc, fg, light);
        }

        if (_page < _pages.size()) {
            var page = _pages[_page] as Page;
            page.draw(dc, _engine, _cfg, fg, bg, light);
        }
    }

    // The values of the cockpit: the big number, the two secondary values and the zone.
    // A page never draws here, so the effort cannot be replaced by the page below.
    hidden function _drawHeader(dc as Graphics.Dc, fg as Number, light as Boolean) as Void {
        var m = DeviceProfile.margin(dc);
        var top = _statusH;
        var bottom = DeviceProfile.contentTop(dc, _cfg.layout);
        var center = top + (bottom - top) / 2 - 8;

        var metric = "power";
        if (_cfg.primary >= 0 && _cfg.primary < _cfg.mainMetrics.size()) {
            metric = _cfg.mainMetrics[_cfg.primary] as String;
        }

        var value = Values.text(metric, _engine, _cfg);
        var font = DeviceProfile.bigFont(dc);
        if (dc.getTextWidthInPixels(value, font) > _w - 2 * m) {
            font = Graphics.FONT_NUMBER_MEDIUM;
        }
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_w / 2, center, font, value,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var parts = [];
        for (var i = 0; i < _cfg.mainMetrics.size(); i++) {
            if (i == _cfg.primary) { continue; }
            var key = _cfg.mainMetrics[i] as String;
            if (key.equals(metric)) { continue; }
            parts.add(Values.text(key, _engine, _cfg));
        }
        var third = _w / 3;
        var secY = bottom - dc.getFontHeight(DeviceProfile.valueFont(dc)) - 4;
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < parts.size() && k < 2; k++) {
            dc.drawText(third * (k + 1), secY, DeviceProfile.valueFont(dc),
                        parts[k] as String, Graphics.TEXT_JUSTIFY_CENTER);
        }

        _drawZoneChip(dc, fg, light);

        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, bottom, _w, bottom);
    }

    hidden function _drawZoneChip(dc as Graphics.Dc, fg as Number, light as Boolean) as Void {
        var m = DeviceProfile.margin(dc);
        var font = DeviceProfile.labelFont(dc);
        var label = "Z" + (_engine.zone + 1).toString();
        var tw = dc.getTextWidthInPixels(label, font);
        var x = _w - m - tw;
        var y = _statusH + 4;

        dc.setColor(Palette.zone(_engine.zone), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - 6, y + 2, 3, dc.getFontHeight(font) - 4);
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, label, Graphics.TEXT_JUSTIFY_LEFT);
    }

    hidden function _drawStatus(dc as Graphics.Dc, fg as Number, light as Boolean) as Void {
        var h = _statusH;
        var m = DeviceProfile.margin(dc);
        var labelFont = DeviceProfile.labelFont(dc);
        var page = _pages[_page] as Page;

        // left: page name, then what is missing next to it
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(m, 2, labelFont, page.name(), Graphics.TEXT_JUSTIFY_LEFT);

        // "P" power, "H" heart rate, "S" speed/GPS, "II" timer paused: a value that
        // is not there is never drawn as a real number (docs/06-ui-ux-audit.md, D4/D5).
        var miss = _missing();
        if (miss.length() > 0) {
            dc.setColor(Palette.warn(light), Graphics.COLOR_TRANSPARENT);
            dc.drawText(m + dc.getTextWidthInPixels(page.name(), labelFont) + 8, 2,
                        labelFont, miss, Graphics.TEXT_JUSTIFY_LEFT);
        }

        // right: clock, battery, profile version
        var clock = System.getClockTime();
        var right = Format.pad2(clock.hour) + ":" + Format.pad2(clock.min);
        var stats = System.getSystemStats();
        right = right + "  " + stats.battery.format("%.0f") + "%";
        if (_cfg.profileVersion > 0) {
            right = right + "  v" + _cfg.profileVersion.toString();
        }
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_w - m, 2, labelFont, right, Graphics.TEXT_JUSTIFY_RIGHT);

        // page rail: one segment per page, the current one in full ink, so the rider
        // knows how many pages are on and which one is on screen (D3).
        var n = _pages.size();
        if (n > 1) {
            var segW = (_w - 2 * m) / n;
            for (var i = 0; i < n; i++) {
                dc.setColor((i == _page) ? fg : Palette.line(light),
                            Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(m + i * segW, h - 4, segW - 2, 2);
            }
        }

        dc.setColor(Palette.line(light), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, h, _w, h);
    }

    // The badges are useless in the first seconds of a ride (nothing is paired yet),
    // so they only start once the timer is moving.
    hidden function _missing() as String {
        var s = "";
        if (_engine.elapsed <= 5) { return s; }
        if (!_engine.hasPower) { s = s + "P"; }
        if (!_engine.hasHr) { s = s + "H"; }
        if (!_engine.hasSpeed) { s = s + "S"; }
        if (_engine.paused) { s = s + "II"; }
        return s;
    }

    // Tap zones: status bar = theme, big number = cycle metric,
    // lower left/right = previous/next page. Returns true to consume the tap.
    function handleTap(x as Number, y as Number) as Boolean {
        if (y <= _statusH) {
            _cfg.lightTheme = !_cfg.lightTheme;
            _cfg.theme = _cfg.lightTheme ? "light" : "dark";
        } else if (y < _h * 0.55) {
            if (_cfg.mainMetrics.size() > 0) {
                _cfg.primary = (_cfg.primary + 1) % _cfg.mainMetrics.size();
            }
        } else {
            if (x < _w / 2) {
                _page = (_page - 1 + _pages.size()) % _pages.size();
            } else {
                _page = (_page + 1) % _pages.size();
            }
        }
        WatchUi.requestUpdate();
        return true;
    }
}
