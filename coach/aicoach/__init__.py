"""AI Coach: analysis side of Garmin AI Evolution.

Reads ride power streams, fits the athlete model and produces a versioned profile that the
data field consumes as settings. See docs/02-architecture.md and docs/03-science.md.
"""

from .fit import power_stream, read_fit, ride_streams  # noqa: F401
from .model import (  # noqa: F401
    AthleteProfile,
    CriticalPower,
    SubstrateRate,
    air_density,
    build_profile,
    cda_from_steady_state,
    critical_power_2p,
    dfa_alpha1,
    durability_index,
    fuel_plan,
    heat_power_penalty,
    heat_strain_index,
    intensity_factor,
    mean_maximal_power,
    normalized_power,
    power_from_cda,
    rolling_mean,
    substrate_oxidation,
    training_stress_score,
    wprime_balance_integral,
    wprime_balance_ode,
)
from .store import history, latest_profile, rollback_if_worse, save_profile  # noqa: F401

__all__ = [
    "AthleteProfile",
    "CriticalPower",
    "SubstrateRate",
    "air_density",
    "build_profile",
    "cda_from_steady_state",
    "critical_power_2p",
    "dfa_alpha1",
    "durability_index",
    "fuel_plan",
    "heat_power_penalty",
    "heat_strain_index",
    "intensity_factor",
    "mean_maximal_power",
    "normalized_power",
    "power_from_cda",
    "rolling_mean",
    "substrate_oxidation",
    "training_stress_score",
    "wprime_balance_integral",
    "wprime_balance_ode",
    "read_fit",
    "power_stream",
    "ride_streams",
    "save_profile",
    "latest_profile",
    "history",
    "rollback_if_worse",
]
