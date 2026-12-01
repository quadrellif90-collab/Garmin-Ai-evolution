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
        if (_cfg.pageEnabled[:weather])  { _pages.add(new PlaceholderPage("Weather", "M2")); }
        if (_cfg.pageEnabled[:lap])      { _pages.add(new LapPage()); }
        if (_cfg.pageEnabled[:analysis]) { _pages.add(new AnalysisPage()); }
        if (_cfg.pageEnabled[:body])     { _pages.add(new PlaceholderPage("Body", "M2")); }
        if (_cfg.pageEnabled[:workout])  { _pages.add(new PlaceholderPage("Workout", "M2")); }
        if (_cfg.pageEnabled[:bike])     { _pages.add(new PlaceholderPage("Bike", "M2")); }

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

        var light = _cfg.lightTheme;
        var bg = Palette.background(light);
        var fg = Palette.foreground(light);

        dc.setColor(bg, bg);
        dc.clear();

        _drawStatus(dc, fg, light);

        if (_page < _pages.size()) {
            var page = _pages[_page] as Page;
            page.draw(dc, _engine, _cfg, fg, bg, light);
        }
    }

    hidden function _drawStatus(dc as Graphics.Dc, fg as Number, light as Boolean) as Void {
        var h = _statusH;

        // left: page name
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(DeviceProfile.margin(dc), 2, DeviceProfile.labelFont(dc),
                    (_pages[_page] as Page).name(), Graphics.TEXT_JUSTIFY_LEFT);

        // right: clock, battery, profile version
        var clock = System.getClockTime();
        var label = Format.pad2(clock.hour) + ":" + Format.pad2(clock.min);
        var stats = System.getSystemStats();
        label = label + "  " + stats.battery.format("%.0f") + "%";
        if (_cfg.profileVersion > 0) {
            label = label + "  v" + _cfg.profileVersion.toString();
        }
        dc.drawText(_w - DeviceProfile.margin(dc), 2, DeviceProfile.labelFont(dc),
                    label, Graphics.TEXT_JUSTIFY_RIGHT);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, h, _w, h);
    }

    // Tap zones: status bar = theme, big number = cycle metric,
    // lower left/right = previous/next page. Returns true to consume the tap.
    function handleTap(x as Number, y as Number) as Boolean {
        if (y <= _statusH) {
            _cfg.lightTheme = !_cfg.lightTheme;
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
