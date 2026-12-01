import Toybox.Lang;
import Toybox.Math;

// Normalized power: 30 s rolling average, fourth power mean, fourth root (Coggan).
//
// One implementation only: the whole ride and every lap use an instance of this class, so
// the two can never drift apart. The rolling average divides by the samples actually
// collected, so a window that is still filling up is not diluted with zeros (the first
// seconds of a ride or of a lap would otherwise be underestimated).
//
// The same formula lives in coach/aicoach/model.py:normalized_power and is pinned by
// coach/tests/test_np_window.py: change one, change the other.
class NpWindow {

    hidden var _ring as Array = [];
    hidden var _idx as Number = 0;
    hidden var _filled as Number = 0;
    hidden var _accum as Float = 0.0;
    hidden var _count as Number = 0;

    function initialize() {
        reset();
    }

    function reset() as Void {
        _ring = new [NP_WINDOW_SAMPLES];
        for (var i = 0; i < NP_WINDOW_SAMPLES; i++) {
            _ring[i] = 0.0;
        }
        _idx = 0;
        _filled = 0;
        _accum = 0.0;
        _count = 0;
    }

    // Adds one 1 Hz sample and updates the running mean of the fourth powers.
    function push(p as Float) as Void {
        _ring[_idx] = p;
        _idx = (_idx + 1) % NP_WINDOW_SAMPLES;
        if (_filled < NP_WINDOW_SAMPLES) { _filled++; }

        var sum = 0.0;
        for (var k = 0; k < NP_WINDOW_SAMPLES; k++) {
            var v = _ring[k];
            if (v != null) { sum += v as Float; }
        }
        var rolling = sum / _filled;
        _accum += Math.pow(rolling, 4.0).toFloat();
        _count++;
    }

    // 0.0 until the first sample: no data must not look like a weak effort.
    function np() as Float {
        if (_count <= 0) { return 0.0; }
        return Math.pow(_accum / _count, 0.25).toFloat();
    }

    function samples() as Number {
        return _count;
    }
}
