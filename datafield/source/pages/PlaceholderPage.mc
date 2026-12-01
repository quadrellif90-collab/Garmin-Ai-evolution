import Toybox.Lang;
import Toybox.Graphics;

// Weather, Body, Workout and Bike are built in M2 (docs/01-product-spec.md).
// They exist now so pages can be switched on and the layout is already navigable.
class PlaceholderPage extends Page {

    hidden var _name as String;
    hidden var _note as String;

    function initialize(pageName as String, note as String) {
        _name = pageName;
        _note = note;
    }

    function name() as String {
        return _name;
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var m = DeviceProfile.margin(dc);
        var status = DeviceProfile.statusHeight(dc);

        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, status + (h - status) * 0.35, DeviceProfile.bigFont(dc),
                    _note, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Palette.muted(light), Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, status + (h - status) * 0.55, DeviceProfile.labelFont(dc),
                    _name + " page: milestone M2", Graphics.TEXT_JUSTIFY_CENTER);

        // keep the page visibly alive while it is a stub
        dc.drawLine(m, h - m, w - m, h - m);
    }
}
