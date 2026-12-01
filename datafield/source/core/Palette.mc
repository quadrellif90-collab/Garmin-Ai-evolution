import Toybox.Lang;
import Toybox.Graphics;

// Zone colors as plain hex values: the same source works on 64-color and 16-bit screens,
// Connect IQ quantizes them on older devices and the relative contrast is preserved.
const ZONE_COLORS = [
    0x3B82F6, // Z1 blue
    0x22C55E, // Z2 green
    0xEAB308, // Z3 yellow
    0xF97316, // Z4 orange
    0xEF4444, // Z5 red
    0xA855F7, // Z6 purple
    0x78716C  // Z7 stone
];

class Palette {

    static function zone(z as Number) as Number {
        if (z < 0) { return ZONE_COLORS[0]; }
        if (z > 6) { return ZONE_COLORS[6]; }
        return ZONE_COLORS[z];
    }

    static function background(light as Boolean) as Number {
        return light ? 0xF5F5F4 : 0x0A0A0A;
    }

    static function foreground(light as Boolean) as Number {
        return light ? 0x1C1917 : 0xFAFAF9;
    }

    static function muted(light as Boolean) as Number {
        return light ? 0x57534E : 0xA8A29E;
    }

    static function good(light as Boolean) as Number {
        return light ? 0x15803D : 0x4ADE80;
    }

    static function warn(light as Boolean) as Number {
        return light ? 0xB45309 : 0xFBBF24;
    }

    static function bad(light as Boolean) as Number {
        return light ? 0xB91C1C : 0xF87171;
    }
}
