"""Reference values for the normalized power formula.

The data field computes NP incrementally in datafield/source/core/NpWindow.mc, the coach
computes it in aicoach.model.normalized_power. Both must agree with the numbers below and
with each other, so a change on one side that is not mirrored on the other fails here
instead of showing up as a wrong number on the device.

The rule both sides implement: 30 s rolling average, mean of the fourth powers, fourth
root. The rolling average divides by the samples actually collected, so a window that is
still filling up is not diluted with zeros.
"""

from __future__ import annotations

import unittest

from aicoach.model import normalized_power

WINDOW = 30


def device_np(power, window: int = WINDOW) -> float:
    """Mirror of NpWindow.push()/np(): ring buffer, partial window, running mean."""
    ring = [0.0] * window
    idx = 0
    filled = 0
    accum = 0.0
    count = 0
    for p in power:
        ring[idx] = float(p)
        idx = (idx + 1) % window
        filled = min(filled + 1, window)
        accum += (sum(ring) / filled) ** 4
        count += 1
    if count == 0:
        return 0.0
    return (accum / count) ** 0.25


class NormalizedPowerReference(unittest.TestCase):
    def test_no_samples_is_zero(self):
        self.assertEqual(normalized_power([]), 0.0)
        self.assertEqual(device_np([]), 0.0)

    def test_short_constant_ride_is_not_diluted(self):
        # 10 s at 250 W: the window holds 10 samples, not 30, so NP is 250 W.
        self.assertAlmostEqual(normalized_power([250.0] * 10), 250.0, places=6)
        self.assertAlmostEqual(device_np([250.0] * 10), 250.0, places=6)

    def test_constant_ride_at_the_window_boundary(self):
        for n in (1, 29, 30, 31, 120):
            self.assertAlmostEqual(normalized_power([250.0] * n), 250.0, places=6)
            self.assertAlmostEqual(device_np([250.0] * n), 250.0, places=6)

    def test_two_samples_have_a_closed_form(self):
        # First sample: window holds only 100 W. Second: 100 W and 300 W average 200 W.
        # NP = ((100^4 + 200^4) / 2)^0.25 = (850_000_000)^0.25 = 170.7476...
        expected = 850_000_000 ** 0.25
        self.assertAlmostEqual(normalized_power([100.0, 300.0]), expected, places=6)
        self.assertAlmostEqual(device_np([100.0, 300.0]), expected, places=6)

    def test_one_minute_reference_value(self):
        # 30 s at 250 W then 30 s at 150 W. Hand-checkable: the first 30 rolling averages
        # are 250 W, then they slide towards 150 W; the fourth power mean is dominated by
        # the first half, so NP stays well above the 200 W arithmetic average.
        power = [250.0] * 30 + [150.0] * 30
        self.assertAlmostEqual(normalized_power(power), 230.6, places=1)
        self.assertAlmostEqual(device_np(power), 230.6, places=1)

    def test_both_implementations_agree(self):
        # Deterministic, non-trivial pattern: 300 samples of a repeating ramp.
        power = [float((i * 37) % 320) for i in range(300)]
        self.assertAlmostEqual(normalized_power(power), device_np(power), places=9)

    def test_stopped_seconds_still_count(self):
        # Coasting is real data: zeros inside the window lower NP, they are not skipped.
        coasting = [250.0] * 15 + [0.0] * 15
        self.assertLess(normalized_power(coasting), 250.0)
        self.assertAlmostEqual(normalized_power(coasting), device_np(coasting), places=9)


if __name__ == "__main__":
    unittest.main()
