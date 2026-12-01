using Toybox.Graphics;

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

    static function scale(dc as Graphics.Dc) as Float {
        return dc.getWidth() / 282.0;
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
}
