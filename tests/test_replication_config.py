import json
import csv
import math
import re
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

        repeatability = (
            REPOSITORY
            / "code"
            / "matlab"
            / "validation"
            / "run_author_l1l2_repeatability.m"
        ).read_text(encoding="utf-8")
        self.assertIn("same_structure(first.result, second.result)", repeatability)
        self.assertIn("compatibility_output_sha256", repeatability)
        self.assertIn("numeric_value_count", repeatability)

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
        author_path = (
            REPOSITORY
            / "scs-og-code"
            / "Data"
            / "Instruments"
            / "managed_portfolios_anom_d_50.csv"
        )
        with author_path.open(newline="", encoding="utf-8-sig") as stream:
            author_columns = set(next(csv.reader(stream))[3:])
        self.assertTrue(
            {row["factor_id"] for row in panels["raw"]["published_rows"]}
            .issubset(author_columns)
        )
        for panel in panels.values():
            self.assertEqual(panel["expected_factor_count"], 50)
            identifiers = [row["factor_id"] for row in panel["published_rows"]]
            self.assertEqual(len(identifiers), len(set(identifiers)))

    def test_published_main_tables_02_and_03_have_valid_factor_ids(self):
        wfr_path = REPOSITORY / "code" / "config" / "characteristics" / "wfr.json"
        wfr = json.loads(wfr_path.read_text(encoding="utf-8"))
        wfr_ids = set(wfr["ratio_characteristics"] + wfr["return_characteristics"])

        table2_path = REPOSITORY / "code" / "config" / "published_main_table_02.json"
        table2 = json.loads(table2_path.read_text(encoding="utf-8"))
        table2_panels = {panel["id"]: panel for panel in table2["panels"]}
        self.assertEqual(table2["target_id"], "main_table_02")
        self.assertEqual(table2["source"]["pdf_page"], 41)
        self.assertEqual(set(table2_panels), {"raw", "pc"})
        self.assertTrue(
            {
                row["factor_id"]
                for row in table2_panels["raw"]["published_rows"]
            }.issubset(wfr_ids)
        )
        for panel in table2_panels.values():
            self.assertEqual(len(panel["published_rows"]), 11)
            self.assertEqual(panel["expected_factor_count"], 80)

        table3_path = REPOSITORY / "code" / "config" / "published_main_table_03.json"
        table3 = json.loads(table3_path.read_text(encoding="utf-8"))
        self.assertEqual(table3["target_id"], "main_table_03")
        self.assertEqual(table3["source"]["pdf_page"], 46)
        self.assertEqual(len(table3["panels"]), 2)
        for panel in table3["panels"]:
            self.assertEqual(len(panel["published_rows"]), 11)
            self.assertEqual(panel["coefficient_comparison"], "absolute")
            for row in panel["published_rows"]:
                match = re.fullmatch(r"PC([1-9][0-9]*)", row["factor_id"])
                self.assertIsNotNone(match)
                self.assertLessEqual(int(match.group(1)), panel["expected_factor_count"])

    def test_published_main_table_04_is_complete_three_by_four_grid(self):
        path = REPOSITORY / "code" / "config" / "published_main_table_04.json"
        config = json.loads(path.read_text(encoding="utf-8"))
        columns = [column["id"] for column in config["benchmark_columns"]]

        self.assertEqual(config["target_id"], "main_table_04")
        self.assertEqual(config["source"]["pdf_page"], 50)
        self.assertEqual(config["units"], "annualized_percent")
        self.assertEqual(len(columns), 4)
        self.assertEqual(len(columns), len(set(columns)))
        self.assertEqual(len(config["rows"]), 3)
        for row in config["rows"]:
            self.assertEqual(set(row["estimates"]), set(columns))
            for estimate in row["estimates"].values():
                self.assertGreater(estimate["standard_error"], 0)

    def test_published_appendix_mean_return_tables_match_characteristic_counts(self):
        anomaly_path = (
            REPOSITORY / "code" / "config" / "characteristics" / "anomalies.json"
        )
        anomalies = json.loads(anomaly_path.read_text(encoding="utf-8"))
        wfr_path = REPOSITORY / "code" / "config" / "characteristics" / "wfr.json"
        wfr = json.loads(wfr_path.read_text(encoding="utf-8"))
        expected_counts = {
            "published_appendix_table_01.json": len(anomalies["signals"]),
            "published_appendix_table_02.json": len(
                wfr["ratio_characteristics"] + wfr["return_characteristics"]
            ),
        }

        for filename, expected_count in expected_counts.items():
            path = REPOSITORY / "code" / "config" / filename
            config = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(config["expected_row_count"], expected_count)
            self.assertEqual(
                set(config["columns"]), {"full_sample", "pre_2005", "post_2005"}
            )
            for values in config["columns"].values():
                self.assertEqual(len(values), expected_count)
                self.assertTrue(all(math.isfinite(value) for value in values))

        appendix1_path = (
            REPOSITORY / "code" / "config" / "published_appendix_table_01.json"
        )
        appendix1 = json.loads(appendix1_path.read_text(encoding="utf-8"))
        self.assertEqual(appendix1["annualization_factor"], 252)
        self.assertEqual(appendix1["cutoff_date"], "2005-01-01")
        self.assertEqual(appendix1["expected_input"]["rows"], 11141)
        self.assertEqual(
            appendix1["expected_input"]["pre_2005_rows"]
            + appendix1["expected_input"]["post_2005_rows"],
            appendix1["expected_input"]["rows"],
        )
        driver = (
            REPOSITORY
            / "code"
            / "matlab"
            / "drivers"
            / "run_appendix_table_01_benchmark.m"
        )
        driver_text = driver.read_text(encoding="utf-8")
        for artifact in ("data.json", "table.csv", "verification.json"):
            self.assertIn(artifact, driver_text)

    def test_published_appendix_pc_variance_points_are_well_formed(self):
        path = REPOSITORY / "code" / "config" / "published_appendix_table_03.json"
        config = json.loads(path.read_text(encoding="utf-8"))

        self.assertEqual(config["target_id"], "appendix_table_03")
        self.assertEqual(config["source"]["pdf_page"], 21)
        self.assertTrue(
            config["dataset_preprocessing"]["ff25"]["devol_unconditionally"]
        )
        self.assertFalse(
            config["dataset_preprocessing"]["managed_portfolios"][
                "devol_unconditionally"
            ]
        )
        self.assertEqual(len(config["datasets"]), 5)
        self.assertEqual(
            len({dataset["dataset_id"] for dataset in config["datasets"]}), 5
        )
        for dataset in config["datasets"]:
            pcs = [point["pc"] for point in dataset["points"]]
            cumulative = [point["cumulative"] for point in dataset["points"]]
            self.assertEqual(pcs, sorted(pcs))
            self.assertLessEqual(max(pcs), dataset["expected_factor_count"])
            self.assertEqual(cumulative, sorted(cumulative))
            for point in dataset["points"]:
                self.assertGreaterEqual(point["variance"], 0)
                self.assertGreaterEqual(point["cumulative"], 0)
                self.assertLessEqual(point["cumulative"], 100)

        driver = (
            REPOSITORY
            / "code"
            / "matlab"
            / "drivers"
            / "run_appendix_table_03_available_benchmark.m"
        ).read_text(encoding="utf-8")
        self.assertIn("complete_target = false", driver)
        self.assertIn("missing_datasets", driver)
        self.assertIn("scs_pc_variance", driver)

    def test_every_published_table_contract_is_registered(self):
        registry_path = REPOSITORY / "code" / "config" / "replication_targets.json"
        registry = json.loads(registry_path.read_text(encoding="utf-8"))
        registered = {target["id"] for target in registry["targets"]}
        contracts = sorted(
            (REPOSITORY / "code" / "config").glob("published_*_table_*.json")
        )

        self.assertEqual(len(contracts), 7)
        for path in contracts:
            contract = json.loads(path.read_text(encoding="utf-8"))
            self.assertIn(contract["target_id"], registered)


if __name__ == "__main__":
    unittest.main()
