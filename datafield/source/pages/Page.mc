import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Common surface of the data field pages, so the view can hold them in one Array
// and call name()/draw() without an untyped Object.
class Page {

    function name() as String {
        return "";
    }

    function draw(dc as Graphics.Dc, e as Engine, cfg as Config,
                  fg as Number, bg as Number, light as Boolean) as Void {
    }

    // The page name comes from the resources, not from the code: a language folder
    // (resources-ita, resources-deu, ...) renames the pages without touching a class
    // (docs/06-ui-ux-audit.md, D11).
    function title(id as Lang.ResourceId) as String {
        var s = WatchUi.loadResource(id);
        if (s == null) { return ""; }
        return s.toString();
    }
}
