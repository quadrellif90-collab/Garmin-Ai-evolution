"""Command line: build the athlete profile from FIT files, offline.

    python3 -m aicoach build --fit rides/ --out profile.json --store profile/
    python3 -m aicoach backtest --profile profile/profile-v2.json --fit rides/

No network and no account: the FIT stay where the rider puts them, and the profile JSON
is what the rider copies into the Connect IQ settings (docs/04-data-privacy.md).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from .fit import ride_streams
from .model import PROFILE_DURATIONS, build_profile, mean_maximal_power
from .store import save_profile


def backtest_mae(profile: dict, streams: list[list[float]]) -> float | None:
    """Mean absolute error of P = CP + W'/t over the best efforts of every ride."""
    cp = float(profile["cp_w"])
    wprime = float(profile["wprime_j"])
    errors = []
    for stream in streams:
        bests = mean_maximal_power(stream, PROFILE_DURATIONS)
        for duration in PROFILE_DURATIONS:
            observed = bests.get(duration, 0.0)
            if observed <= 0:
                continue
            errors.append(abs(cp + wprime / duration - observed))
    if not errors:
        return None
    return sum(errors) / len(errors)


def _parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="aicoach")
    sub = parser.add_subparsers(dest="command", required=True)

    build = sub.add_parser("build", help="build a profile from the FIT of your rides")
    build.add_argument("--fit", required=True, help="a FIT file or a folder of FIT files")
    build.add_argument("--out", help="write the profile JSON here instead of stdout")
    build.add_argument("--store", help="version the profile in this folder")
    build.add_argument("--ftp", type=float, default=None, help="manual FTP (W)")
    build.add_argument("--weight", type=float, default=75.0, help="weight (kg)")

    back = sub.add_parser("backtest", help="error of a profile against your rides")
    back.add_argument("--profile", required=True, help="profile JSON")
    back.add_argument("--fit", required=True, help="a FIT file or a folder of FIT files")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = _parser().parse_args(argv)
    streams = ride_streams(args.fit)
    if not streams:
        print(f"no FIT with a usable power stream: {args.fit}", file=sys.stderr)
        return 1

    if args.command == "build":
        profile = build_profile(streams, ftp_w=args.ftp, weight_kg=args.weight)
        text = json.dumps(profile.to_dict(), indent=2, ensure_ascii=False)
        if args.out:
            Path(args.out).write_text(text + "\n", encoding="utf-8")
        else:
            print(text)
        if args.store:
            print(f"stored {save_profile(profile, args.store, source=str(args.fit))}")
        mae = backtest_mae(profile.to_dict(), streams)
        if mae is not None:
            print(f"backtest MAE {mae:.1f} W on {len(streams)} ride", file=sys.stderr)
        return 0

    profile = json.loads(Path(args.profile).read_text(encoding="utf-8"))
    mae = backtest_mae(profile, streams)
    if mae is None:
        print("no best effort to compare", file=sys.stderr)
        return 1
    print(f"backtest MAE {mae:.1f} W on {len(streams)} ride")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
