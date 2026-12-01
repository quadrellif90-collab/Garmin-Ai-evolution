import Toybox.Graphics;
import Toybox.Lang;

// Common surface of the data field pages, so the view can hold them in one Array
// and call name()/draw() without an untyped Object.
class Page {

    function name() as String {
        return "";
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
    }
}
