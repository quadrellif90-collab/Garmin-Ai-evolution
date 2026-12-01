"""Physiological models used by the AI Coach.

Every formula here is documented, with its reference and its limits, in docs/03-science.md.
The module has no third-party dependencies: it runs anywhere python3 runs, which keeps the
self-hosted service simple and the numbers testable.

Units: power in W, time in s, work in J, speed in m/s, mass in kg, temperature in degC.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Iterable, Sequence

# Best efforts the athlete profile is fitted on: 2, 5 and 20 minutes. The data field uses
# the same three points in Engine._fitCp (datafield/source/core/Engine.mc), so coach and
# device fit the same curve on the same samples.
PROFILE_DURATIONS = [120, 300, 1200]

# ---------------------------------------------------------------------------
# Critical Power / W'
# ---------------------------------------------------------------------------


@dataclass
class CriticalPower:
    cp: float
    wprime: float
    r2: float
    points: int

    def power_at(self, duration_s: float) -> float:
        """Power sustainable for duration_s under the 2-parameter model."""
        if duration_s <= 0:
            raise ValueError("duration must be > 0")
        return self.cp + self.wprime / duration_s


def critical_power_2p(
    durations_s: Sequence[float], powers_w: Sequence[float]
) -> CriticalPower:
    """Least-squares fit of P = CP + W'/t on best-effort points.

    At least three points between 2 and 20 minutes are recommended: with two points the fit
    is exact but has no way to show its own error (r2 is meaningless).
    """
    if len(durations_s) != len(powers_w):
        raise ValueError("durations and powers must have the same length")
    if len(durations_s) < 2:
        raise ValueError("at least two best-effort points are required")

    xs = [1.0 / t for t in durations_s]
    ys = [float(p) for p in powers_w]
    n = len(xs)
    mean_x = sum(xs) / n
    mean_y = sum(ys) / n

    sxx = sum((x - mean_x) ** 2 for x in xs)
    if sxx == 0:
        raise ValueError("durations must differ")

    sxy = sum((x - mean_x) * (y - mean_y) for x, y in zip(xs, ys))
    slope = sxy / sxx
    intercept = mean_y - slope * mean_x

    ss_tot = sum((y - mean_y) ** 2 for y in ys)
    ss_res = sum((y - (intercept + slope * x)) ** 2 for x, y in zip(xs, ys))
    r2 = 1.0 - (ss_res / ss_tot) if ss_tot > 0 else 1.0

    return CriticalPower(cp=intercept, wprime=slope, r2=r2, points=n)


# ---------------------------------------------------------------------------
# W' balance
# ---------------------------------------------------------------------------


def _tau_wprime(cp: float, mean_sub_cp_power: float) -> float:
    """Skiba's time constant: slower recovery the closer the recovery is to CP."""
    dcp = max(cp - mean_sub_cp_power, 0.0)
    return 546.0 * math.exp(-0.01 * dcp) + 316.0


def wprime_balance_ode(
    power: Iterable[float], cp: float, wprime: float, dt: float = 1.0
) -> list[float]:
    """Differential W' balance model (Skiba & Clarke 2021; Pugh et al. 2022).

    Incremental, so it can run at 1 Hz on a device: above CP the balance drops by the
    surplus power, below CP it recovers exponentially. Never returns a negative balance.
    """
    if wprime <= 0:
        raise ValueError("wprime must be positive")

    balance = wprime
    sub_sum = 0.0
    sub_count = 0
    out: list[float] = []

    for p in power:
        if p > cp:
            balance -= (p - cp) * dt
        else:
            sub_sum += p
            sub_count += 1
            tau = _tau_wprime(cp, sub_sum / sub_count)
            balance = wprime - (wprime - balance) * math.exp(-dt / tau)

        balance = min(max(balance, 0.0), wprime)
        out.append(balance)

    return out


def wprime_balance_integral(
    power: Sequence[float], cp: float, wprime: float, dt: float = 1.0
) -> list[float]:
    """Integral (Skiba 2012) model, kept as the reference for validation.

    O(n^2) by design: it is the slow, well-known model, not the one that runs on the device.
    """
    if wprime <= 0:
        raise ValueError("wprime must be positive")

    sub_powers = [p for p in power if p <= cp]
    mean_sub = sum(sub_powers) / len(sub_powers) if sub_powers else cp
    tau = _tau_wprime(cp, mean_sub)

    out: list[float] = []
    for t in range(len(power)):
        expended = 0.0
        for u in range(t):
            surplus = max(power[u] - cp, 0.0) * dt
            expended += surplus * math.exp(-(t - u) * dt / tau)
        out.append(min(max(wprime - expended, 0.0), wprime))
    return out


# ---------------------------------------------------------------------------
# Load metrics
# ---------------------------------------------------------------------------


def rolling_mean(values: Sequence[float], window: int) -> list[float]:
    if window <= 0:
        raise ValueError("window must be positive")
    out: list[float] = []
    acc = 0.0
    for i, v in enumerate(values):
        acc += v
        if i >= window:
            acc -= values[i - window]
        out.append(acc / min(i + 1, window))
    return out


def normalized_power(power: Sequence[float], window: int = 30) -> float:
    """30 s rolling average, fourth power mean, fourth root (Coggan)."""
    if not power:
        return 0.0
    rolled = rolling_mean(power, window)
    return (sum(p ** 4 for p in rolled) / len(rolled)) ** 0.25


def intensity_factor(np_w: float, ftp_w: float) -> float:
    if ftp_w <= 0:
        raise ValueError("ftp must be positive")
    return np_w / ftp_w


def training_stress_score(seconds: float, np_w: float, ftp_w: float) -> float:
    if ftp_w <= 0:
        raise ValueError("ftp must be positive")
    return (seconds * np_w * intensity_factor(np_w, ftp_w)) / (ftp_w * 3600.0) * 100.0


def mean_maximal_power(power: Sequence[float], durations_s: Sequence[int]) -> dict[int, float]:
    """Best mean power for each duration, from the recorded samples (1 Hz assumed)."""
    result: dict[int, float] = {}
    for d in durations_s:
        if d <= 0 or d > len(power):
            result[d] = 0.0
            continue
        acc = sum(power[:d])
        best = acc
        for i in range(d, len(power)):
            acc += power[i] - power[i - d]
            if acc > best:
                best = acc
        result[d] = best / d
    return result


# ---------------------------------------------------------------------------
# Substrate oxidation
# ---------------------------------------------------------------------------


@dataclass
class SubstrateRate:
    cho_g_min: float
    fat_g_min: float
    vo2_l_min: float
    rer: float
    kcal_per_hour: float


def substrate_oxidation(
    power_w: float,
    cp_w: float | None = None,
    vo2max_ml_kg_min: float | None = None,
    weight_kg: float = 75.0,
    efficiency: float = 0.21,
) -> SubstrateRate:
    """Estimate carbohydrate and fat oxidation from power (Frayn equations).

    Without indirect calorimetry this is an estimate: VO2 comes from gross efficiency and
    RER is modelled from relative intensity. Typical error is +-10-15%, so the UI should show
    it as a range, not as a precise number.

    The Jeukendrup form carries a -1.77 constant that drives fat oxidation negative above
    roughly RER 0.87, so the resulting rates no longer add up to the measured energy cost.
    The Frayn equations are used instead: they are closed in the physiological RER range and
    the resulting kcal/h matches VO2 within a few percent.
    """
    if power_w < 0:
        raise ValueError("power must be >= 0")
    if efficiency <= 0 or efficiency >= 1:
        raise ValueError("efficiency must be between 0 and 1")

    # 20.9 kJ of energy per litre of O2, mechanical efficiency applied.
    vo2_l_min = power_w / (efficiency * 348.33)

    if vo2max_ml_kg_min and weight_kg > 0 and vo2max_ml_kg_min > 0:
        max_vo2 = vo2max_ml_kg_min * weight_kg / 1000.0
        rel = min(vo2_l_min / max_vo2, 1.5)
    elif cp_w and cp_w > 0:
        rel = min(power_w / cp_w, 1.5)
    else:
        rel = min(power_w / 250.0, 1.5)

    rer = min(max(0.82 + 0.10 * rel, 0.82), 0.99)
    vco2_l_min = rer * vo2_l_min

    cho_g_min = max(4.55 * vco2_l_min - 3.21 * vo2_l_min, 0.0)
    fat_g_min = max(1.67 * (vo2_l_min - vco2_l_min), 0.0)

    # 4 kcal/g CHO, 9 kcal/g fat
    kcal_per_hour = (cho_g_min * 4.0 + fat_g_min * 9.0) * 60.0

    return SubstrateRate(
        cho_g_min=cho_g_min,
        fat_g_min=fat_g_min,
        vo2_l_min=vo2_l_min,
        rer=rer,
        kcal_per_hour=kcal_per_hour,
    )


def fuel_plan(
    duration_h: float,
    cho_target_g_h: float,
    sweat_rate_l_h: float = 0.8,
    sodium_mg_l: float = 600.0,
) -> dict[str, float]:
    """Race-day fueling plan with the current intake ceiling and a gut-training ramp.

    Literature supports 90-120 g/h with multiple transportable carbohydrates (1:0.8), but
    only after gut training: the first hours start lower and ramp up.
    """
    ceiling = 120.0
    target = min(max(cho_target_g_h, 30.0), ceiling)

    ramp = []
    hours = max(int(math.ceil(duration_h)), 1)
    for h in range(hours):
        frac = min(1.0, (h + 1) / 2.0)  # reach the target by the second hour
        ramp.append(round(target * frac, 1))

    return {
        "cho_g_h_target": target,
        "cho_g_total": sum(ramp),
        "cho_g_by_hour": ramp,
        "fluid_ml_h": sweat_rate_l_h * 1000.0,
        "sodium_mg_h": sweat_rate_l_h * sodium_mg_l,
        "carbs_per_bottle_g": target * 0.75,  # one bottle covers ~45 min at target
    }


# ---------------------------------------------------------------------------
# Heat
# ---------------------------------------------------------------------------


def heat_strain_index(core_temp_c: float, threshold_c: float = 38.5, ceiling_c: float = 40.0) -> float:
    """0 = no strain, 100 = ceiling. A single number the rider can act on."""
    if ceiling_c <= threshold_c:
        raise ValueError("ceiling must be above threshold")
    return min(max((core_temp_c - threshold_c) / (ceiling_c - threshold_c), 0.0), 1.0) * 100.0


def heat_power_penalty(core_temp_c: float, acclimatized: bool = False) -> float:
    """Estimated power loss at a given core temperature, as a fraction (0.03-0.08).

    Heat acclimatisation reduces the penalty; it is a model, not a measurement.
    """
    strain = heat_strain_index(core_temp_c) / 100.0
    penalty = 0.03 + 0.05 * strain
    if acclimatized:
        penalty *= 0.7
    return min(max(penalty, 0.0), 0.08)


# ---------------------------------------------------------------------------
# Durability
# ---------------------------------------------------------------------------


def durability_index(p5min_fresh_w: float, p5min_late_w: float) -> float:
    """Fraction of the fresh 5-minute power still available late in the ride.

    Below 0.90 the athlete fades more than expected: conservative pacing and more fuel.
    Experimental metric (2023-2024 literature): compare it only with itself.
    """
    if p5min_fresh_w <= 0:
        raise ValueError("fresh power must be positive")
    return p5min_late_w / p5min_fresh_w


# ---------------------------------------------------------------------------
# Aerodynamics
# ---------------------------------------------------------------------------


def cda_from_steady_state(
    power_w: float,
    speed_ms: float,
    grade_pct: float = 0.0,
    mass_kg: float = 75.0,
    rho: float = 1.225,
    crr: float = 0.005,
    g: float = 9.81,
) -> float:
    """CdA from a quasi-steady-state effort; valid only on straight, constant-power roads."""
    if speed_ms <= 0:
        raise ValueError("speed must be positive")
    if rho <= 0:
        raise ValueError("air density must be positive")

    theta = math.atan(grade_pct / 100.0)
    rolling = crr * mass_kg * g * speed_ms
    climbing = mass_kg * g * math.sin(theta) * speed_ms
    aero_power = power_w - rolling - climbing
    return aero_power / (0.5 * rho * speed_ms**3)


def power_from_cda(
    cda: float,
    speed_ms: float,
    grade_pct: float = 0.0,
    mass_kg: float = 75.0,
    rho: float = 1.225,
    crr: float = 0.005,
    g: float = 9.81,
) -> float:
    """Forward model, used to test the inverse and to plan pacing."""
    theta = math.atan(grade_pct / 100.0)
    rolling = crr * mass_kg * g * speed_ms
    climbing = mass_kg * g * math.sin(theta) * speed_ms
    return 0.5 * rho * cda * speed_ms**3 + rolling + climbing


def air_density(altitude_m: float, temp_c: float = 15.0, pressure_hpa: float = 1013.25) -> float:
    """Air density with altitude and temperature, so CdA stays comparable across days."""
    pressure = pressure_hpa * (1.0 - 2.25577e-5 * altitude_m) ** 5.25588
    return (pressure * 100.0) / (287.05 * (temp_c + 273.15))


# ---------------------------------------------------------------------------
# DFA-alpha1
# ---------------------------------------------------------------------------


def dfa_alpha1(rr_ms: Sequence[float], box_sizes: Sequence[int] = (4, 8, 16)) -> float:
    """Short-term scaling exponent alpha1 of detrended fluctuation analysis.

    alpha1 ~ 0.75 marks VT1, ~0.50 marks VT2. Needs clean beat-to-beat intervals over a
    ~2 minute window: artifacts must be removed before calling this function.
    """
    if len(rr_ms) < max(box_sizes) * 2:
        raise ValueError("not enough RR intervals for the requested box sizes")

    mean_rr = sum(rr_ms) / len(rr_ms)
    profile: list[float] = []
    acc = 0.0
    for rr in rr_ms:
        acc += rr - mean_rr
        profile.append(acc)

    log_n: list[float] = []
    log_f: list[float] = []
    for n in box_sizes:
        windows = len(profile) // n
        if windows < 2:
            continue
        total = 0.0
        for w in range(windows):
            segment = profile[w * n : (w + 1) * n]
            idx = list(range(n))
            mean_x = sum(idx) / n
            mean_y = sum(segment) / n
            sxx = sum((x - mean_x) ** 2 for x in idx)
            sxy = sum((x - mean_x) * (y - mean_y) for x, y in zip(idx, segment))
            slope = sxy / sxx if sxx else 0.0
            intercept = mean_y - slope * mean_x
            residual = 0.0
            for x, y in zip(idx, segment):
                fit = intercept + slope * x
                residual += (y - fit) ** 2
            total += residual / n
        f = math.sqrt(total / windows)
        if f <= 0:
            continue
        log_n.append(math.log(n))
        log_f.append(math.log(f))

    if len(log_n) < 2:
        raise ValueError("box sizes too large for the data")

    mean_x = sum(log_n) / len(log_n)
    mean_y = sum(log_f) / len(log_f)
    sxx = sum((x - mean_x) ** 2 for x in log_n)
    sxy = sum((x - mean_x) * (y - mean_y) for x, y in zip(log_n, log_f))
    return sxy / sxx if sxx else 0.0


# ---------------------------------------------------------------------------
# Athlete profile
# ---------------------------------------------------------------------------


@dataclass
class AthleteProfile:
    cp_w: float
    wprime_j: float
    ftp_w: float
    confidence: float
    source_rides: int
    durability_index: float = 1.0
    vo2max_ml_kg_min: float | None = None
    weight_kg: float = 75.0
    cho_max_g_h: float = 90.0
    heat_acclimatized: bool = False
    pmax_w: float | None = None
    version: int = 1
    notes: list[str] = field(default_factory=list)

    def zones(self) -> list[dict[str, float | str]]:
        """Power zones derived from CP, which is more stable than an hour-based FTP."""
        boundaries = [0.0, 0.55, 0.76, 0.91, 1.06, 1.21, 1.51, 2.0]
        zones = []
        for i in range(7):
            zones.append(
                {
                    "name": f"Z{i + 1}",
                    "low": round(self.cp_w * boundaries[i], 0),
                    "high": round(self.cp_w * boundaries[i + 1], 0),
                }
            )
        return zones

    def to_dict(self) -> dict:
        return {
            "version": self.version,
            "cp_w": round(self.cp_w, 1),
            "wprime_j": round(self.wprime_j, 0),
            "ftp_w": round(self.ftp_w, 1),
            "pmax_w": self.pmax_w,
            "confidence": round(self.confidence, 2),
            "source_rides": self.source_rides,
            "durability_index": round(self.durability_index, 3),
            "vo2max_ml_kg_min": self.vo2max_ml_kg_min,
            "weight_kg": self.weight_kg,
            "cho_max_g_h": self.cho_max_g_h,
            "heat_acclimatized": self.heat_acclimatized,
            "zones": self.zones(),
            "notes": self.notes,
        }


def build_profile(
    rides: Sequence[Sequence[float]],
    ftp_w: float | None = None,
    weight_kg: float = 75.0,
    vo2max_ml_kg_min: float | None = None,
) -> AthleteProfile:
    """Build a versioned athlete profile from ride power streams (1 Hz).

    Confidence comes from the number of rides with a usable 2-20 minute effort and from the
    fit quality: a profile fitted on two rides is not the same as one fitted on twelve, and
    the device shows that confidence so the rider can judge it.
    """
    pool: dict[int, float] = {}
    durations = PROFILE_DURATIONS
    usable = 0

    for power in rides:
        if len(power) < max(durations):
            continue
        bests = mean_maximal_power(power, durations)
        if bests[1200] <= 0 or bests[300] <= bests[1200]:
            continue
        usable += 1
        for d, v in bests.items():
            if v > pool.get(d, 0.0):
                pool[d] = v

    if len(pool) >= 2:
        durations_sorted = sorted(pool)
        fit = critical_power_2p(durations_sorted, [pool[d] for d in durations_sorted])
        cp, wprime, r2 = fit.cp, fit.wprime, fit.r2
    else:
        cp, wprime, r2 = (ftp_w or 250.0) * 1.05, 20000.0, 0.0

    confidence = min(1.0, 0.35 + 0.05 * usable + 0.4 * max(min(r2, 1.0), 0.0))
    notes = []
    if usable < 5:
        notes.append("few rides with a 2-20 min effort: profile may shift after the next hard ride")
    if r2 < 0.97:
        notes.append("power-duration fit is noisy: check for missing or spiky power data")

    return AthleteProfile(
        cp_w=cp,
        wprime_j=wprime,
        ftp_w=ftp_w or cp * 0.95,
        confidence=confidence,
        source_rides=usable,
        vo2max_ml_kg_min=vo2max_ml_kg_min,
        weight_kg=weight_kg,
        notes=notes,
    )
