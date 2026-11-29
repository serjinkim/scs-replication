import json
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]


class ReplicationConfigTest(unittest.TestCase):
    def test_author_benchmark_cases_are_unique_and_frozen(self):
        path = REPOSITORY / "code" / "config" / "author_benchmarks.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        cases = config["cases"]
        identifiers = [case["id"] for case in cases]

        self.assertEqual(len(identifiers), len(set(identifiers)))
        self.assertEqual(
            set(identifiers),
            {
                "ff25_daily_l2",
                "anomaly50_daily_l2",
                "ff25_daily_l1l2_raw",
                "ff25_daily_l1l2_pc",
                "anomaly50_daily_l1l2_raw",
                "anomaly50_daily_l1l2_pc",
            },
        )
        for case in cases:
            self.assertIn(case["estimator"], {"SCS_L2est", "SCS_L1L2est"})
            self.assertEqual(case["objective"], "CSR2")
            self.assertEqual(case["gridsize"], 100)
            self.assertEqual(case["kfold"], 3)
            self.assertGreater(case["expected_rows"], 0)
            self.assertGreater(case["expected_assets"], 0)
            if case["estimator"] == "SCS_L1L2est":
                self.assertEqual(case["status"], "patched_author_code")

    def test_tolerances_are_positive_and_repeatability_is_tighter(self):
        path = REPOSITORY / "code" / "config" / "tolerances.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        repeat = config["author_benchmark_repeatability"]
        cross_machine = config["cross_machine_numeric"]

        for group in (repeat, cross_machine):
            self.assertGreater(group["absolute"], 0)
            self.assertGreater(group["relative"], 0)
        self.assertLessEqual(repeat["absolute"], cross_machine["absolute"])
        self.assertLessEqual(repeat["relative"], cross_machine["relative"])


if __name__ == "__main__":
    unittest.main()
