import hashlib
import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


class ReplicationPipelineTest(unittest.TestCase):
    def setUp(self):
        self.config = json.loads(
            (ROOT / "code/config/replication.json").read_text()
        )
        self.anomalies = json.loads(
            (ROOT / "code/config/characteristics/anomalies.json").read_text()
        )
        self.wfr = json.loads(
            (ROOT / "code/config/characteristics/wfr.json").read_text()
        )

    def test_assignment_sample_split_is_explicit(self):
        self.assertEqual(self.config["paper_end"], "2017-12-31")
        self.assertEqual(self.config["extension_start"], "2018-01-01")
        self.assertEqual(
            set(self.config["scratch_samples"]),
            {"anomaly50", "wfr80", "anomaly1375", "wfr3400"},
        )

    def test_characteristic_counts_match_paper(self):
        self.assertEqual(len(self.anomalies["signals"]), 50)
        self.assertEqual(len(self.wfr["ratio_characteristics"]), 68)
        self.assertEqual(len(self.wfr["return_characteristics"]), 12)
        self.assertEqual(
            self.config["scratch_samples"]["anomaly1375"]["factor_count"],
            1375,
        )
        self.assertEqual(
            self.config["scratch_samples"]["wfr3400"]["factor_count"],
            3400,
        )

    def test_finra_contract_is_unambiguous(self):
        self.assertEqual(
            self.config["short_interest"]["required_columns"],
            ["permno", "short_date", "available_date", "short_shares"],
        )
        self.assertEqual(self.config["short_interest"]["units"], "shares")
        documentation = (ROOT / "DATA_REQUIREMENTS.md").read_text()
        for column in self.config["short_interest"]["required_columns"]:
            self.assertIn(f"`{column}`", documentation)

    def test_entrypoints_and_handoff_documents_exist(self):
        required = [
            "code/matlab/prepare_scs_inputs.m",
            "code/matlab/run_scs_replication.m",
            "RUN.md",
            "DATA_REQUIREMENTS.md",
            "REPLICATION_NOTES.md",
        ]
        for relative in required:
            self.assertTrue((ROOT / relative).is_file(), relative)

    def test_author_l1l2_source_remains_frozen(self):
        source = ROOT / "scs-og-code/SCS_L1L2est.m"
        digest = hashlib.sha256(source.read_bytes()).hexdigest()
        self.assertEqual(
            digest,
            "74304db82004dc986e100579622510d2233d558d89923795829b547d7fa0081c",
        )

    def test_preflight_declares_known_blockers(self):
        preflight = (
            ROOT / "code/matlab/preprocessing/scs_preflight_inputs.m"
        ).read_text()
        self.assertIn("short_interest", preflight)
        self.assertIn("(Book Equity) field", preflight)
        self.assertEqual(self.config["file_names"]["ff49_sic_map"], "Siccodes49.txt")

    def test_monthly_lags_use_calendar_keys(self):
        signal_code = (
            ROOT / "code/matlab/preprocessing/scs_add_crsp_signals.m"
        ).read_text()
        panel_code = (
            ROOT / "code/matlab/preprocessing/scs_build_monthly_signal_panel.m"
        ).read_text()
        self.assertIn("monthKey", signal_code)
        self.assertIn("monthKey", panel_code)
        self.assertIn("panel.date - calmonths(1)", panel_code)


if __name__ == "__main__":
    unittest.main()
