"""Versioned store of the athlete profile: one JSON file per version, one changelog line.

The device only reads the values from the settings, so the store keeps the truth on the
coach side: `profile-vN.json` is immutable, `history.jsonl` says what changed and why,
and a profile that makes the backtest worse is rolled back instead of shipped
(docs/02-architecture.md §5, ROADMAP S4.2-S4.4).
"""
from __future__ import annotations

import json
import re
from pathlib import Path

from .model import AthleteProfile

VERSION_RE = re.compile(r"profile-v(\d+)\.json$")
HISTORY = "history.jsonl"


def save_profile(profile: AthleteProfile, directory, source: str = "") -> Path:
    """Write the next immutable version and append its line to the changelog."""
    folder = Path(directory)
    folder.mkdir(parents=True, exist_ok=True)

    version = 1
    for path in folder.iterdir():
        match = VERSION_RE.search(path.name)
        if match:
            version = max(version, int(match.group(1)) + 1)

    profile.version = version
    data = profile.to_dict()
    path = folder / f"profile-v{version}.json"
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    line = {
        "version": version,
        "source": source,
        "cp_w": data["cp_w"],
        "wprime_j": data["wprime_j"],
        "confidence": data["confidence"],
        "notes": data["notes"],
    }
    with (folder / HISTORY).open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(line, ensure_ascii=False) + "\n")

    return path


def latest_profile(directory) -> dict | None:
    """The newest profile as a dict, or None when the store is empty."""
    folder = Path(directory)
    if not folder.is_dir():
        return None

    newest = 0
    newest_path = None
    for path in folder.iterdir():
        match = VERSION_RE.search(path.name)
        if match and int(match.group(1)) > newest:
            newest = int(match.group(1))
            newest_path = path

    if newest_path is None:
        return None
    return json.loads(newest_path.read_text(encoding="utf-8"))


def history(directory) -> list[dict]:
    """Every changelog line, oldest first."""
    path = Path(directory) / HISTORY
    if not path.is_file():
        return []
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line]


def rollback_if_worse(old_mae: float, new_mae: float, tolerance: float = 0.0) -> bool:
    """True when the new profile must not ship: the backtest got worse.

    The rule is documented in ROADMAP S4.4: a new CP/W' that makes the predicted
    power-duration curve worse than the shipped one is not pushed to the device.
    """
    return new_mae > old_mae + tolerance
