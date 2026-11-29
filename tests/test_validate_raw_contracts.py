import importlib.util
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]
MODULE_PATH = REPOSITORY / "code" / "python" / "validate_raw_contracts.py"
SPEC = importlib.util.spec_from_file_location("validate_raw_contracts", MODULE_PATH)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


def dataset(path, columns):
    return {
        "path": path,
        "source": path,
        "format": "delimited_table",
        "column_count": len(columns),
        "columns": [{"name": name} for name in columns],
    }


class RawContractValidationTest(unittest.TestCase):
    def test_case_insensitive_columns_and_absolute_paths(self):
        contract = {
            "id": "ccm",
            "contract_state": "strict",
            "path_prefix": "data/raw/wrds/ccm/",
            "allow_multiple": False,
            "required_columns": ["gvkey", "lpermno", "linkdt"],
        }
        observed = dataset(
            "/computer/project/data/raw/wrds/ccm/link.csv.gz",
            ["GVKEY", "LPERMNO", "LINKDT"],
        )
        result = MODULE.validate_contract(contract, [observed])
        self.assertTrue(result["structural_pass"])
        self.assertTrue(result["ready_for_ingestion"])

    def test_missing_column_and_multiple_file_failures(self):
        contract = {
            "id": "annual",
            "contract_state": "provisional_until_manifest",
            "path_prefix": "data/raw/wrds/compustat/annual/",
            "allow_multiple": False,
            "required_columns": ["gvkey", "datadate", "oiadp"],
        }
        observed = [
            dataset("data/raw/wrds/compustat/annual/a.csv", ["gvkey", "datadate"]),
            dataset("data/raw/wrds/compustat/annual/b.csv", ["gvkey", "datadate"]),
        ]
        result = MODULE.validate_contract(contract, observed)
        self.assertFalse(result["structural_pass"])
        self.assertTrue(result["multiplicity_failure"])
        self.assertEqual(
            result["sources"][0]["missing_required_columns"], ["oiadp"]
        )

    def test_provisional_source_can_pass_structure_but_is_not_ready(self):
        contract = {
            "id": "daily",
            "contract_state": "awaiting_manifest",
            "path_prefix": "data/raw/wrds/crsp/daily/",
            "allow_multiple": True,
            "required_columns": [],
        }
        observed = dataset("data/raw/wrds/crsp/daily/part.csv.gz", ["permno"])
        result = MODULE.validate_contract(contract, [observed])
        self.assertTrue(result["structural_pass"])
        self.assertFalse(result["ready_for_ingestion"])

    def test_manifest_without_privacy_declaration_cannot_pass(self):
        contracts = {
            "schema_version": 1,
            "sources": [
                {
                    "id": "ccm",
                    "contract_state": "strict",
                    "path_prefix": "data/raw/wrds/ccm/",
                    "allow_multiple": False,
                    "required_columns": ["gvkey"],
                }
            ],
        }
        manifest = {
            "manifest_version": 1,
            "inventory_id": "a" * 64,
            "datasets": [dataset("data/raw/wrds/ccm/link.csv", ["gvkey"])],
            "discovery_errors": [],
            "inspection_errors": [],
        }

        result = MODULE.validate(manifest, contracts)

        self.assertFalse(result["privacy_pass"])
        self.assertFalse(result["structural_pass"])
        self.assertFalse(result["ready_for_ingestion"])


if __name__ == "__main__":
    unittest.main()
