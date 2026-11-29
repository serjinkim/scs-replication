import importlib.util
import json
import tempfile
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]
MODULE_PATH = REPOSITORY / "code" / "python" / "check_replication_targets.py"
SPEC = importlib.util.spec_from_file_location("check_replication_targets", MODULE_PATH)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class ReplicationTargetTest(unittest.TestCase):
    def test_registry_has_all_twenty_unique_targets(self):
        path = REPOSITORY / "code" / "config" / "replication_targets.json"
        registry = json.loads(path.read_text(encoding="utf-8"))
        targets = registry["targets"]
        identifiers = [target["id"] for target in targets]

        self.assertEqual(registry["expected_target_count"], 20)
        self.assertEqual(len(targets), 20)
        self.assertEqual(len(set(identifiers)), 20)
        self.assertEqual(
            sum(target["source"] == "main_paper" for target in targets), 12
        )
        self.assertEqual(
            sum(target["source"] == "internet_appendix" for target in targets),
            8,
        )
        for target in targets:
            self.assertEqual(len(target["required_artifacts"]), 3)
            self.assertTrue(target["required_artifacts"][-1].endswith("verification.json"))

    def test_target_requires_artifacts_and_passing_verification(self):
        registry = {
            "schema_version": 1,
            "targets": [
                {
                    "id": "one",
                    "source": "main_paper",
                    "kind": "table",
                    "number": 1,
                    "title": "Example",
                    "required_artifacts": [
                        "results/one/data.json",
                        "results/one/table.csv",
                        "results/one/verification.json",
                    ],
                }
            ],
        }
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            missing = MODULE.build_status(registry, root)
            self.assertFalse(missing["complete"])
            self.assertEqual(missing["targets"][0]["status"], "missing")

            result_dir = root / "results" / "one"
            result_dir.mkdir(parents=True)
            (result_dir / "data.json").write_text("{}", encoding="utf-8")
            (result_dir / "table.csv").write_text("a\n", encoding="utf-8")
            (result_dir / "verification.json").write_text(
                json.dumps({"pass": False}), encoding="utf-8"
            )
            failed = MODULE.build_status(registry, root)
            self.assertEqual(failed["targets"][0]["status"], "unverified")

            (result_dir / "verification.json").write_text(
                json.dumps({"pass": True}), encoding="utf-8"
            )
            passed = MODULE.build_status(registry, root)
            self.assertTrue(passed["complete"])
            self.assertEqual(passed["targets"][0]["status"], "verified")


if __name__ == "__main__":
    unittest.main()
