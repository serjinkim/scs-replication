import copy
import importlib.util
import json
import tempfile
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]
MODULE_PATH = REPOSITORY / "code" / "python" / "verify_main_table_01.py"
SPEC = importlib.util.spec_from_file_location("verify_main_table_01", MODULE_PATH)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class MainTable01VerificationTest(unittest.TestCase):
    def setUp(self):
        path = REPOSITORY / "code" / "config" / "published_main_table_01.json"
        self.config = json.loads(path.read_text(encoding="utf-8"))

    @staticmethod
    def make_report(panel):
        rows = panel["published_rows"]
        labels = [row["factor_id"] for row in rows]
        coefficients = [row["coefficient"] for row in rows]
        t_statistics = [row["absolute_t_statistic"] for row in rows]
        while len(labels) < panel["expected_factor_count"]:
            number = len(labels) + 1
            labels.append(f"unused_{number}")
            coefficients.append(0.01)
            t_statistics.append(0.01)
        if panel["id"] == "pc":
            coefficients = [-value for value in coefficients]
        return {
            "case_id": panel["case_id"],
            "result_status": "patched_author_code",
            "git_commit": "a" * 40,
            "author_release_sha256": "b" * 64,
            "compatibility_patch": {"output_sha256": "c" * 64},
            "result": {
                "l2": {
                    "factor_labels": labels,
                    "absolute_t_statistics": t_statistics,
                    "optimal": {"coefficients": coefficients},
                }
            },
        }

    def make_reports(self):
        return {
            panel["id"]: self.make_report(panel) for panel in self.config["panels"]
        }

    def test_published_rows_and_pc_sign_invariance_pass(self):
        verification = MODULE.verify_table(self.config, self.make_reports())

        self.assertTrue(verification["pass"])
        self.assertEqual(len(verification["panels"]), 2)
        self.assertEqual(
            sum(len(panel["rows"]) for panel in verification["panels"]), 22
        )

    def test_numeric_mismatch_fails_without_hiding_other_rows(self):
        reports = self.make_reports()
        reports = copy.deepcopy(reports)
        reports["raw"]["result"]["l2"]["optimal"]["coefficients"][0] += 0.02

        verification = MODULE.verify_table(self.config, reports)

        self.assertFalse(verification["pass"])
        raw = next(panel for panel in verification["panels"] if panel["id"] == "raw")
        self.assertFalse(raw["rows"][0]["coefficient_pass"])
        self.assertTrue(all(row["t_statistic_pass"] for row in raw["rows"]))

    def test_writes_all_registered_artifacts(self):
        verification = MODULE.verify_table(self.config, self.make_reports())
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            raw_path = root / "raw.json"
            pc_path = root / "pc.json"
            raw_path.write_text("{}\n", encoding="utf-8")
            pc_path.write_text("{}\n", encoding="utf-8")
            output = root / "output"

            MODULE.write_outputs(
                output, verification, {"raw": raw_path, "pc": pc_path}
            )

            self.assertTrue((output / "data.json").is_file())
            self.assertTrue((output / "table.csv").is_file())
            self.assertTrue((output / "verification.json").is_file())
            saved = json.loads(
                (output / "verification.json").read_text(encoding="utf-8")
            )
            self.assertTrue(saved["pass"])


if __name__ == "__main__":
    unittest.main()
