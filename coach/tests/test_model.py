import random
import unittest

from aicoach.model import (
    air_density,
    build_profile,
    cda_from_steady_state,
    critical_power_2p,
    dfa_alpha1,
    durability_index,
    fuel_plan,
    heat_power_penalty,
    heat_strain_index,
    mean_maximal_power,
    normalized_power,
    power_from_cda,
    substrate_oxidation,
    training_stress_score,
    wprime_balance_integral,
    wprime_balance_ode,
)


class CriticalPowerTests(unittest.TestCase):
    def test_recovers_known_parameters(self):
        cp, wprime = 300.0, 20000.0
        durations = [120, 180, 300, 600, 1200]
        powers = [cp + wprime / d for d in durations]

        fit = critical_power_2p(durations, powers)

        self.assertAlmostEqual(fit.cp, cp, places=6)
        self.assertAlmostEqual(fit.wprime, wprime, places=6)
        self.assertAlmostEqual(fit.r2, 1.0, places=9)

    def test_rejects_mismatched_input(self):
        with self.assertRaises(ValueError):
            critical_power_2p([60, 300], [400])

    def test_power_at(self):
        fit = critical_power_2p([120, 300, 600], [466.7, 366.7, 333.3])
        self.assertGreater(fit.power_at(60), fit.power_at(600))


class WPrimeBalanceTests(unittest.TestCase):
    def test_depletion_matches_surplus_work(self):
        cp, wprime = 300.0, 20000.0
        balance = wprime_balance_ode([350.0] * 60, cp, wprime)
        # 50 W above CP for 60 s = 3000 J
        self.assertAlmostEqual(balance[-1], wprime - 3000.0, delta=1.0)

    def test_never_negative_and_capped(self):
        balance = wprime_balance_ode([900.0] * 120, 250.0, 15000.0)
        self.assertTrue(all(0.0 <= b <= 15000.0 for b in balance))
        self.assertEqual(balance[-1], 0.0)

    def test_recovery_is_monotonic(self):
        power = [400.0] * 30 + [150.0] * 120
        balance = wprime_balance_ode(power, 300.0, 20000.0)
        recovery = balance[30:]
        self.assertTrue(all(recovery[i] <= recovery[i + 1] + 1e-9 for i in range(len(recovery) - 1)))
        self.assertGreater(recovery[-1], recovery[0])

    def test_ode_and_integral_are_in_the_same_ballpark(self):
        power = [120.0] * 60 + [380.0] * 60 + [140.0] * 60
        ode = wprime_balance_ode(power, 300.0, 20000.0)
        integral = wprime_balance_integral(power, 300.0, 20000.0)
        self.assertLess(max(abs(a - b) for a, b in zip(ode, integral)), 3000.0)


class LoadMetricTests(unittest.TestCase):
    def test_normalized_power_of_constant_is_the_constant(self):
        self.assertAlmostEqual(normalized_power([250.0] * 600), 250.0, places=6)

    def test_tss_one_hour_at_ftp_is_one_hundred(self):
        self.assertAlmostEqual(training_stress_score(3600, 250.0, 250.0), 100.0, places=6)

    def test_tss_scales_with_intensity(self):
        hard = training_stress_score(1800, 300.0, 250.0)
        easy = training_stress_score(1800, 200.0, 250.0)
        self.assertGreater(hard, easy)

    def test_mmp_known_values(self):
        power = [100.0] * 10 + [400.0] * 10
        best = mean_maximal_power(power, [5, 10, 20])
        self.assertAlmostEqual(best[5], 400.0)
        self.assertAlmostEqual(best[10], 400.0)
        self.assertAlmostEqual(best[20], 250.0)


class SubstrateTests(unittest.TestCase):
    def test_carbohydrate_rises_with_intensity(self):
        low = substrate_oxidation(150.0, cp_w=300.0)
        high = substrate_oxidation(330.0, cp_w=300.0)
        self.assertGreater(high.cho_g_min, low.cho_g_min)

    def test_fat_is_present_at_endurance_pace(self):
        rate = substrate_oxidation(200.0, cp_w=300.0)
        self.assertGreater(rate.fat_g_min, 0.0)
        self.assertGreater(rate.cho_g_min, 0.0)

    def test_rates_are_plausible(self):
        # 250 W, 75 kg, ~21% efficiency: ~3.4 L/min VO2 and a few g/min of CHO
        rate = substrate_oxidation(250.0, cp_w=300.0)
        self.assertTrue(3.0 < rate.vo2_l_min < 3.9, rate.vo2_l_min)
        self.assertTrue(1.0 < rate.cho_g_min < 4.0, rate.cho_g_min)
        self.assertTrue(0.0 < rate.fat_g_min < 1.5, rate.fat_g_min)

    def test_fuel_plan_respects_ceiling(self):
        plan = fuel_plan(4.0, cho_target_g_h=140.0)
        self.assertEqual(plan["cho_g_h_target"], 120.0)
        self.assertGreater(plan["fluid_ml_h"], 0)
        self.assertEqual(len(plan["cho_g_by_hour"]), 4)


class HeatTests(unittest.TestCase):
    def test_index_bounds(self):
        self.assertEqual(heat_strain_index(37.0), 0.0)
        self.assertEqual(heat_strain_index(41.0), 100.0)
        self.assertAlmostEqual(heat_strain_index(39.25), 50.0, places=6)

    def test_penalty_window(self):
        self.assertAlmostEqual(heat_power_penalty(38.5), 0.03, places=6)
        self.assertGreater(heat_power_penalty(39.9), heat_power_penalty(38.6))
        self.assertLess(heat_power_penalty(39.9, acclimatized=True), heat_power_penalty(39.9))
        self.assertLessEqual(heat_power_penalty(40.5), 0.08)


class DurabilityTests(unittest.TestCase):
    def test_index(self):
        self.assertAlmostEqual(durability_index(400.0, 360.0), 0.9)

    def test_rejects_zero(self):
        with self.assertRaises(ValueError):
            durability_index(0.0, 300.0)


class AerodynamicsTests(unittest.TestCase):
    def test_cda_round_trip(self):
        cda = 0.28
        speed = 11.0
        power = power_from_cda(cda, speed, grade_pct=2.0, mass_kg=75.0)
        self.assertAlmostEqual(
            cda_from_steady_state(power, speed, grade_pct=2.0, mass_kg=75.0), cda, places=6
        )

    def test_density_falls_with_altitude(self):
        self.assertGreater(air_density(0.0), air_density(2000.0))


class DfaTests(unittest.TestCase):
    def test_white_noise_is_near_half(self):
        rng = random.Random(42)
        rr = [850.0 + rng.gauss(0.0, 25.0) for _ in range(300)]
        alpha = dfa_alpha1(rr)
        self.assertTrue(0.3 < alpha < 0.75, alpha)

    def test_too_few_samples_raises(self):
        with self.assertRaises(ValueError):
            dfa_alpha1([800.0] * 10)


class ProfileTests(unittest.TestCase):
    def test_profile_from_rides(self):
        rides = []
        for _ in range(6):
            rides.append([300.0] * 1200)
        profile = build_profile(rides, ftp_w=280.0, weight_kg=72.0)
        data = profile.to_dict()
        self.assertGreater(data["cp_w"], 0)
        self.assertEqual(len(data["zones"]), 7)
        self.assertGreaterEqual(data["confidence"], 0.0)
        self.assertLessEqual(data["confidence"], 1.0)

    def test_zone_boundaries_are_monotonic(self):
        profile = build_profile([[300.0] * 1200], ftp_w=280.0)
        zones = profile.zones()
        lows = [z["low"] for z in zones]
        self.assertEqual(lows, sorted(lows))
        self.assertEqual(zones[0]["low"], 0.0)


if __name__ == "__main__":
    unittest.main()
