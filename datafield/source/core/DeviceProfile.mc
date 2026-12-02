import Toybox.Lang;
import Toybox.Graphics;

// One design, four screen families:
//   480x800  Edge 1050 / 1060        large
//   420x600  Edge 850 / 550          medium
//   282x470  Edge 1030/1040/Explore  standard
//   246x322  Edge 540/840/530        compact
class DeviceProfile {

    static function isLarge(dc as Graphics.Dc) as Boolean {
        return dc.getWidth() >= 440;
    }

    static function isCompact(dc as Graphics.Dc) as Boolean {
        return dc.getWidth() < 270;
    }

    static function isStandard(dc as Graphics.Dc) as Boolean {
        return !isLarge(dc) && !isCompact(dc);
    }

    static function bigFont(dc as Graphics.Dc) as Graphics.FontType {
        if (isCompact(dc)) { return Graphics.FONT_NUMBER_MEDIUM; }
        return Graphics.FONT_NUMBER_THAI_HOT;
    }

    static function valueFont(dc as Graphics.Dc) as Graphics.FontType {
        return isCompact(dc) ? Graphics.FONT_SMALL : Graphics.FONT_MEDIUM;
    }

    static function labelFont(dc as Graphics.Dc) as Graphics.FontType {
        return isCompact(dc) ? Graphics.FONT_XTINY : Graphics.FONT_TINY;
    }

    static function statusHeight(dc as Graphics.Dc) as Number {
        return isCompact(dc) ? 22 : 30;
    }

    static function margin(dc as Graphics.Dc) as Number {
        return isCompact(dc) ? 4 : 8;
    }

    // --- layout ---------------------------------------------------------------
    // Every page asks for a position instead of repeating a fraction of the screen,
    // so one layout fits 480x800, 420x600, 282x470 and 246x322 and no text lands on
    // top of another one (docs/06-ui-ux-audit.md, D6).
    // These are plain functions on purpose: onUpdate() must not allocate a new object
    // for every frame (docs/02-architecture.md §3).

    static function body(dc as Graphics.Dc) as Number {
        return dc.getHeight() - DeviceProfile.statusHeight(dc);
    }

    // Space between two tiles and between a tile and the screen edge.
    static function gap(dc as Graphics.Dc) as Number {
        return DeviceProfile.isCompact(dc) ? 4 : 6;
    }

    // Vertical centre of the big number.
    static function bigCenterY(dc as Graphics.Dc) as Number {
        return DeviceProfile.statusHeight(dc) + (DeviceProfile.body(dc) * 14) / 100;
    }

    // Top of the two secondary values under the big number.
    static function secondaryY(dc as Graphics.Dc) as Number {
        return DeviceProfile.statusHeight(dc) + (DeviceProfile.body(dc) * 36) / 100;
    }

    // Top of the 2x2 tile grid.
    static function tilesTop(dc as Graphics.Dc) as Number {
        return DeviceProfile.statusHeight(dc) + (DeviceProfile.body(dc) * 46) / 100;
    }

    static function tileW(dc as Graphics.Dc) as Number {
        return (dc.getWidth() - 2 * DeviceProfile.margin(dc) - DeviceProfile.gap(dc)) / 2;
    }

    static function tileH(dc as Graphics.Dc) as Number {
        var h = (dc.getHeight() - DeviceProfile.margin(dc) - DeviceProfile.tilesTop(dc) - DeviceProfile.gap(dc)) / 2;
        return (h > 0) ? h : 0;
    }

    // --- cockpit --------------------------------------------------------------
    // In cockpit layout the big number, the two secondary values and the zone chip stay
    // on top and the page turns in the region below, so a rider never loses the effort
    // that the page would otherwise cover (docs/01-product-spec.md §1.3).
    // A full page (layout 1) keeps the EdgePro behaviour and starts at the status bar.

    static function headerHeight(dc as Graphics.Dc, layout as Number) as Number {
        if (layout != 0) { return 0; }
        return (DeviceProfile.body(dc) * 44) / 100;
    }

    // Top of the page region: the status bar plus the header when it is on.
    static function contentTop(dc as Graphics.Dc, layout as Number) as Number {
        return DeviceProfile.statusHeight(dc) + DeviceProfile.headerHeight(dc, layout);
    }

    // Height of the page region, margin included at the bottom.
    static function contentH(dc as Graphics.Dc, layout as Number) as Number {
        var h = dc.getHeight() - DeviceProfile.contentTop(dc, layout) - DeviceProfile.margin(dc);
        return (h > 0) ? h : 0;
    }
}
