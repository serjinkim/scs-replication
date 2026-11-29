import json
import csv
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

    def test_wfr_characteristic_order_has_68_plus_12_fields(self):
        path = REPOSITORY / "code" / "config" / "characteristics" / "wfr.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        ratios = config["ratio_characteristics"]
        returns = config["return_characteristics"]

        self.assertEqual(len(ratios), 68)
        self.assertEqual(len(set(ratios)), 68)
        self.assertEqual(len(returns), 12)
        self.assertEqual(len(set(returns)), 12)
        self.assertEqual(len(ratios) + len(returns), 80)

    def test_raw_contract_ids_are_unique(self):
        path = REPOSITORY / "code" / "config" / "raw_contracts.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        identifiers = [source["id"] for source in config["sources"]]

        self.assertEqual(len(identifiers), len(set(identifiers)))
        self.assertIn("ccm_link_history", identifiers)
        self.assertIn("compustat_annual", identifiers)
        self.assertIn("compustat_quarterly", identifiers)

    def test_anomaly_spec_matches_frozen_author_column_order(self):
        path = (
            REPOSITORY
            / "code"
            / "config"
            / "characteristics"
            / "anomalies.json"
        )
        config = json.loads(path.read_text(encoding="utf-8"))
        signals = config["signals"]
        expected_order = list(range(1, 51))
        configured_columns = [signal["author_return_column"] for signal in signals]

        author_path = (
            REPOSITORY
            / "scs-og-code"
            / "Data"
            / "Instruments"
            / "managed_portfolios_anom_50.csv"
        )
        with author_path.open(newline="", encoding="utf-8-sig") as stream:
            author_columns = next(csv.reader(stream))[3:]

        self.assertEqual(config["expected_signal_count"], 50)
        self.assertEqual([signal["order"] for signal in signals], expected_order)
        self.assertEqual(len({signal["id"] for signal in signals}), 50)
        self.assertEqual(configured_columns, author_columns)
        for signal in signals:
            self.assertTrue(signal["formula"])
            self.assertTrue(signal["timing"])
            self.assertTrue(signal["dependencies"])

    def test_portfolio_construction_contract_is_exact(self):
        path = REPOSITORY / "code" / "config" / "portfolio_construction.json"
        config = json.loads(path.read_text(encoding="utf-8"))

        self.assertEqual(config["minimum_market_cap_share"], 0.0001)
        self.assertEqual(config["ranking"]["ties"], "average_rank")
        self.assertEqual(config["ranking"]["scaled_rank"], "rank / (n + 1)")
        self.assertEqual(config["expected_net_weight"], 0)
        self.assertEqual(config["expected_gross_weight"], 1)

    def test_nonlinear_characteristic_counts_and_no_reranking(self):
        path = REPOSITORY / "code" / "config" / "nonlinear_characteristics.json"
        config = json.loads(path.read_text(encoding="utf-8"))

        self.assertFalse(config["rerank_after_derivation"])
        self.assertEqual(config["expected_counts"]["n_50"], 1375)
        self.assertEqual(config["expected_counts"]["n_80"], 3400)
        self.assertEqual(config["cross_validation_folds"], 2)

    def test_estimation_preprocessing_separates_managed_ff25_and_withheld(self):
        path = REPOSITORY / "code" / "config" / "estimation_preprocessing.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        managed = config["managed_characteristic_portfolios"]["author_parameters"]
        ff25 = config["ff25_portfolios"]["author_parameters"]
        withheld = config["withheld_2005_2017"]

        self.assertTrue(managed["demarket_unconditionally"])
        self.assertFalse(managed["devol_unconditionally"])
        self.assertTrue(
            config["managed_characteristic_portfolios"][
                "author_input_is_already_volatility_scaled"
            ]
        )
        self.assertTrue(ff25["demarket_unconditionally"])
        self.assertTrue(ff25["devol_unconditionally"])
        self.assertTrue(withheld["freeze_market_betas_in_test"])
        self.assertTrue(withheld["freeze_penalties_and_sdf_coefficients_in_test"])

    def test_published_main_table_01_has_two_eleven_row_panels(self):
        path = REPOSITORY / "code" / "config" / "published_main_table_01.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        panels = {panel["id"]: panel for panel in config["panels"]}

        self.assertEqual(config["target_id"], "main_table_01")
        self.assertEqual(set(panels), {"raw", "pc"})
        self.assertEqual(len(panels["raw"]["published_rows"]), 11)
        self.assertEqual(len(panels["pc"]["published_rows"]), 11)
        self.assertEqual(panels["raw"]["coefficient_comparison"], "signed")
        self.assertEqual(panels["pc"]["coefficient_comparison"], "absolute")
        for panel in panels.values():
            self.assertEqual(panel["expected_factor_count"], 50)
            identifiers = [row["factor_id"] for row in panel["published_rows"]]
            self.assertEqual(len(identifiers), len(set(identifiers)))


if __name__ == "__main__":
    unittest.main()
