import copy
import importlib.util
import json
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]
MODULE_PATH = REPOSITORY / "code" / "python" / "validate_download_metadata.py"
SPEC = importlib.util.spec_from_file_location("validate_download_metadata", MODULE_PATH)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class DownloadMetadataValidationTest(unittest.TestCase):
    def setUp(self):
        self.contracts = {
            "sources": [
                {
                    "id": "example",
                    "path_prefix": "data/raw/wrds/example/",
                }
            ]
        }
        self.inventory = {
            "inventory_id": "a" * 64,
            "git_commit": "b" * 40,
            "git_tracked_worktree_clean": True,
            "privacy": {
                "contains_input_observations": False,
                "contains_sample_values": False,
            },
            "datasets": [
                {"path": "data/raw/wrds/example/example.csv.gz"}
            ],
        }
        self.metadata = {
            "schema_version": 1,
            "git_commit": "b" * 40,
            "sources": [
                {
                    "id": "example",
                    "provider": "WRDS",
                    "provider_dataset": "library.table",
                    "retrieval_date": "2026-11-29",
                    "source_vintage": "current as of 2026-11-29",
                    "local_files": [
                        "data/raw/wrds/example/example.csv.gz"
                    ],
                    "requested_coverage": {
                        "start": "all available",
                        "end": "2026-11-29",
                    },
                    "query_filters": {"format": "research"},
                    "export_format": "CSV + gzip",
                    "notes": "none",
                }
            ],
        }

    def test_complete_metadata_matches_inventory(self):
        result = MODULE.validate(self.metadata, self.inventory, self.contracts)

        self.assertTrue(result["pass"])
        self.assertEqual(result["inventory_id"], "a" * 64)
        self.assertEqual(result["assigned_file_count"], 1)

    def test_rejects_secrets_placeholders_and_uninventoried_files(self):
        metadata = copy.deepcopy(self.metadata)
        metadata["sources"][0]["provider_dataset"] = "FILL_ME"
        metadata["sources"][0]["query_filters"]["token"] = "abc"
        metadata["sources"][0]["local_files"] = [
            "data/raw/wrds/example/different.csv.gz"
        ]

        result = MODULE.validate(metadata, self.inventory, self.contracts)

        self.assertFalse(result["pass"])
        combined = "\n".join(result["errors"])
        self.assertIn("placeholder", combined)
        self.assertIn("sensitive key", combined)
        self.assertIn("absent from inventory", combined)
        self.assertIn("not assigned to a source", combined)

    def test_rejects_unsafe_local_path(self):
        metadata = copy.deepcopy(self.metadata)
        metadata["sources"][0]["local_files"] = ["../example.csv.gz"]

        result = MODULE.validate(metadata, self.inventory, self.contracts)

        self.assertFalse(result["pass"])
        self.assertTrue(any("unsafe local file path" in error for error in result["errors"]))

    def test_tracked_template_covers_every_raw_contract_once(self):
        template_path = (
            REPOSITORY
            / "data"
            / "manifests"
            / "raw_download_metadata.template.json"
        )
        contracts_path = REPOSITORY / "code" / "config" / "raw_contracts.json"
        template = json.loads(template_path.read_text(encoding="utf-8"))
        contracts = json.loads(contracts_path.read_text(encoding="utf-8"))
        template_ids = [source["id"] for source in template["sources"]]
        contract_ids = [source["id"] for source in contracts["sources"]]

        self.assertEqual(template_ids, contract_ids)
        self.assertEqual(len(template_ids), len(set(template_ids)))
        self.assertTrue(MODULE.find_placeholder_content(template))


if __name__ == "__main__":
    unittest.main()
