"""Reference values for the CP/W' least-squares fit.

The data field fits ``P = CP + W'/t`` on three best efforts (2, 5 and 20 min) in
``datafield/source/core/Engine.mc:_fitCp``; the coach fits the same model on the same points
in ``aicoach.model.build_profile`` (``PROFILE_DURATIONS``), through
``aicoach.model.critical_power_2p``. The device implementation is Monkey C and cannot be
imported here, so ``device_fit_cp()`` mirrors its arithmetic step by step, and these tests
pin that mirror to ``critical_power_2p`` on the very same points: change one side without
the other and this file fails instead of the device showing a wrong CP or W'.

The source contract also checks that ``_fitCp`` is still fed the 2/5/20 min best efforts and
still uses ``1/t`` on exactly 120, 300 and 1200 s, so a change of sampling points on the
device cannot silently invalidate the comparison.
"""

from __future__ import annotations

import unittest
from pathlib import Path

from aicoach.model import (
    PROFILE_DURATIONS,
    build_profile,
    critical_power_2p,
    mean_maximal_power,
)

# The three best efforts both fits use, in seconds.
FIT_DURATIONS = (120.0, 300.0, 1200.0)

ENGINE_MC = (
    Path(__file__).resolve().parents[2] / "datafield" / "source" / "core" / "Engine.mc"
)


def device_fit_cp(p2: float, p5: float, p20: float) -> tuple[float, float, float]:
    """Mirror of Engine._fitCp(): same operations, same order, same three points."""
    xs = [1.0 / 120.0, 1.0 / 300.0, 1.0 / 1200.0]
    ys = [float(p2), float(p5), float(p20)]

    n = 3
    mx = 0.0
    my = 0.0
    for i in range(n):
        mx += xs[i]
        my += ys[i]
    mx = mx / n
    my = my / n

    sxx = 0.0
    sxy = 0.0
    for i in range(n):
        dx = xs[i] - mx
        dy = ys[i] - my
        sxx += dx * dx
        sxy += dx * dy
    if sxx <= 0.0:
        return (0.0, 0.0, 0.0)

    slope = sxy / sxx
    intercept = my - slope * mx

    ss_tot = 0.0
    ss_res = 0.0
    for i in range(n):
        dy = ys[i] - my
        resid = ys[i] - (intercept + slope * xs[i])
        ss_tot += dy * dy
        ss_res += resid * resid
    r2 = (1.0 - ss_res / ss_tot) if ss_tot > 0.0 else 1.0

    return (intercept, slope, r2)


def coach_fit_cp(p2: float, p5: float, p20: float) -> tuple[float, float, float]:
    fit = critical_power_2p(list(FIT_DURATIONS), [p2, p5, p20])
    return (fit.cp, fit.wprime, fit.r2)


class FitCpReference(unittest.TestCase):
    def assert_same_fit(self, points, places: int = 9):
        device = device_fit_cp(*points)
        coach = coach_fit_cp(*points)
        for d, c in zip(device, coach):
            self.assertAlmostEqual(d, c, places=places, msg=f"points={points}")

    def test_exact_curve_gives_back_cp_and_wprime(self):
        cp, wprime = 300.0, 20000.0
        powers = [cp + wprime / t for t in FIT_DURATIONS]

        device = device_fit_cp(*powers)

        self.assertAlmostEqual(device[0], cp, places=6)
        self.assertAlmostEqual(device[1], wprime, places=3)
        self.assertAlmostEqual(device[2], 1.0, places=9)
        self.assert_same_fit(powers)

    def test_matches_coach_on_plausible_amateur_points(self):
        # 2 min 375 W, 5 min 325 W, 20 min 280 W.
        self.assert_same_fit((375.0, 325.0, 280.0))

    def test_matches_coach_on_noisy_points(self):
        cases = [
            (420.0, 350.0, 300.0),
            (500.0, 390.0, 320.0),
            (280.0, 250.0, 235.0),
            (610.0, 430.0, 330.0),
            (300.0, 300.0, 300.0),
            (270.0, 200.0, 220.0),
        ]
        for points in cases:
            with self.subTest(points=points):
                self.assert_same_fit(points)

    def test_matches_coach_over_a_grid(self):
        # Deterministic sweep over the range the device accepts (CP 50-600 W): no random
        # seed, so a failure is always reproducible.
        for p2 in (250.0, 400.0, 700.0, 1100.0):
            for ratio5 in (0.55, 0.70, 0.85):
                for ratio20 in (0.60, 0.75, 0.90):
                    points = (p2, p2 * ratio5, p2 * ratio5 * ratio20)
                    with self.subTest(points=points):
                        self.assert_same_fit(points)

    def test_constant_points_are_degenerate_but_agree(self):
        # Three equal points: SS_tot is 0, both sides must return r2 = 1 and the mean power.
        device = device_fit_cp(300.0, 300.0, 300.0)
        coach = coach_fit_cp(300.0, 300.0, 300.0)
        self.assertAlmostEqual(device[0], coach[0], places=9)
        self.assertAlmostEqual(device[1], coach[1], places=9)
        self.assertAlmostEqual(device[2], coach[2], places=9)
        self.assertAlmostEqual(device[0], 300.0, places=9)
        self.assertAlmostEqual(device[1], 0.0, places=9)


class ProfileFitReference(unittest.TestCase):
    """build_profile must fit the same points, with the same formula, as the device."""

    def test_profile_uses_the_same_points_as_the_device(self):
        self.assertEqual(tuple(PROFILE_DURATIONS), FIT_DURATIONS)

    def test_profile_matches_critical_power_2p_on_its_own_points(self):
        # Two deterministic rides whose best 5 min is above the best 20 min, so both are
        # usable by build_profile (it skips flat rides, where 5 min == 20 min).
        rides = [
            [200.0 + i * 0.2 for i in range(1200)],
            [380.0 - i * 0.1 for i in range(1200)],
        ]

        pool: dict[int, float] = {}
        for power in rides:
            bests = mean_maximal_power(power, PROFILE_DURATIONS)
            for d, v in bests.items():
                if v > pool.get(d, 0.0):
                    pool[d] = v
        durations = sorted(pool)
        expected = critical_power_2p(durations, [pool[d] for d in durations])

        profile = build_profile(rides, ftp_w=280.0)

        self.assertAlmostEqual(profile.cp_w, expected.cp, places=9)
        self.assertAlmostEqual(profile.wprime_j, expected.wprime, places=6)
        self.assertEqual(profile.source_rides, 2)


class FitCpSourceContract(unittest.TestCase):
    """The mirror above is only meaningful while the device keeps this exact shape."""

    def setUp(self):
        self.source = ENGINE_MC.read_text(encoding="utf-8")

    def test_fit_cp_still_exists(self):
        self.assertRegex(self.source, r"hidden function _fitCp\(p2 as Float, p5 as Float, p20 as Float\)")

    def test_fit_cp_still_uses_the_one_over_t_points(self):
        self.assertIn("var xs = [1.0 / 120.0, 1.0 / 300.0, 1.0 / 1200.0];", self.source)
        self.assertRegex(self.source, r"var ys = \[p2, p5, p20\];")

    def test_profile_still_feeds_best_120_300_1200(self):
        self.assertRegex(self.source, r"_fitCp\(best120, best300, best1200\)")

    def test_plausibility_gate_still_matches_the_coach_documentation(self):
        # CP 50-600 W, W' 3-40 kJ, r2 >= 0.9: the same gate quoted in docs/03-science.md.
        self.assertRegex(
            self.source,
            r"cp >= 50\.0 && cp <= 600\.0 && wp >= 3000\.0 && wp <= 40000\.0 && r2 >= 0\.9",
        )


if __name__ == "__main__":
    unittest.main()
