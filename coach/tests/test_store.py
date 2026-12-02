"""The profile store: versions are immutable, the changelog is appended, rollback is a rule."""
import json
import tempfile
import unittest

from aicoach.model import build_profile
from aicoach.store import history, latest_profile, rollback_if_worse, save_profile


def ride(cp: float = 250.0, wprime: float = 20000.0, seconds: int = 1300):
    """1 Hz power from the 2-parameter model, so the fit has something to find."""
    return [cp + wprime / t for t in range(1, seconds + 1)]


class StoreTest(unittest.TestCase):

    def test_versions_are_numbered_and_immutable(self):
        profile = build_profile([ride(), ride(255.0), ride(245.0)])
        with tempfile.TemporaryDirectory() as tmp:
            first = save_profile(profile, tmp, source="ride-a")
            second = save_profile(profile, tmp, source="ride-b")
            self.assertIn("profile-v1.json", first.name)
            self.assertIn("profile-v2.json", second.name)
            self.assertEqual(latest_profile(tmp)["version"], 2)
            self.assertEqual(len(history(tmp)), 2)
            self.assertIn("cp_w", json.loads(first.read_text(encoding="utf-8")))

    def test_empty_store_has_no_profile(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertIsNone(latest_profile(tmp))
            self.assertEqual(history(tmp), [])

    def test_rollback_when_the_backtest_gets_worse(self):
        self.assertTrue(rollback_if_worse(2.0, 3.0))
        self.assertFalse(rollback_if_worse(2.0, 1.5))
        self.assertFalse(rollback_if_worse(2.0, 2.0))


if __name__ == "__main__":
    unittest.main()
