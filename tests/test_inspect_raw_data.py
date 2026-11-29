import gzip
import json
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parents[1]
SCRIPT = REPO_ROOT / "code" / "python" / "inspect_raw_data.py"
FREEZE_SCRIPT = REPO_ROOT / "code" / "python" / "freeze_author_release.py"


class InspectRawDataTest(unittest.TestCase):
    def test_csv_gzip_and_unstructured_zip_are_metadata_only(self):
        with tempfile.TemporaryDirectory() as temp_name:
            temp = Path(temp_name)
            csv_path = temp / "ccm.csv"
            csv_bytes = (
                b"gvkey,linkdt,lpermno,ret\n"
                b"001004,1982-01-01,10001,0.01\n"
                b"001004,1983-01-01,10001,-99.99\n"
            )
            csv_path.write_bytes(csv_bytes)
            with gzip.open(temp / "ccm.csv.gz", "wb") as stream:
                stream.write(csv_bytes)
            with zipfile.ZipFile(temp / "Siccodes49.zip", "w") as archive:
                archive.writestr("Siccodes49.txt", "1 Agric\n0100-0199 Agriculture\n")

            output = temp / "inventory.json"
            completed = subprocess.run(
                [
                    sys.executable,
                    str(SCRIPT),
                    "--roots",
                    str(temp),
                    "--output",
                    str(output),
                    "--mode",
                    "schema",
                    "--sample-rows",
                    "100",
                ],
                cwd=REPO_ROOT,
                check=False,
                capture_output=True,
                text=True,
            )
            self.assertEqual(completed.returncode, 0, completed.stderr)
            manifest = json.loads(output.read_text(encoding="utf-8"))
            self.assertEqual(len(manifest["datasets"]), 3)
            self.assertRegex(manifest["inventory_id"], r"^[0-9a-f]{64}$")
            self.assertFalse(manifest["privacy"]["contains_input_observations"])
            self.assertFalse(manifest["privacy"]["contains_sample_values"])

            tables = [item for item in manifest["datasets"] if item["format"] == "delimited_table"]
            self.assertEqual(len(tables), 2)
            self.assertEqual(
                [column["name"] for column in tables[0]["columns"]],
                ["gvkey", "linkdt", "lpermno", "ret"],
            )
            self.assertEqual(tables[0]["columns"][1]["date_formats"], ["%Y-%m-%d"])
            self.assertRegex(tables[0]["schema_sha256"], r"^[0-9a-f]{64}$")
            self.assertEqual(tables[0]["schema_sha256"], tables[1]["schema_sha256"])

            text_files = [item for item in manifest["datasets"] if item["format"] == "unstructured_text"]
            self.assertEqual(len(text_files), 1)
            self.assertEqual(text_files[0]["column_count"], 0)
            serialized = output.read_text(encoding="utf-8")
            self.assertNotIn("Agriculture", serialized)
            self.assertNotIn("001004", serialized)

            second_output = temp / "inventory_second.json"
            second = subprocess.run(
                [
                    sys.executable,
                    str(SCRIPT),
                    "--roots",
                    str(temp),
                    "--output",
                    str(second_output),
                    "--mode",
                    "schema",
                    "--sample-rows",
                    "100",
                ],
                cwd=REPO_ROOT,
                check=False,
                capture_output=True,
                text=True,
            )
            self.assertEqual(second.returncode, 0, second.stderr)
            second_manifest = json.loads(second_output.read_text(encoding="utf-8"))
            self.assertEqual(manifest["inventory_id"], second_manifest["inventory_id"])

    def test_author_release_inventory_is_deterministic(self):
        with tempfile.TemporaryDirectory() as temp_name:
            temp = Path(temp_name)
            release = temp / "release"
            release.mkdir()
            (release / "a.m").write_text("function y = a(x)\ny = x;\nend\n", encoding="utf-8")
            (release / "b.csv").write_text("date,value\n2020-01-01,1\n", encoding="utf-8")
            first = temp / "first.json"
            second = temp / "second.json"

            for output in (first, second):
                completed = subprocess.run(
                    [
                        sys.executable,
                        str(FREEZE_SCRIPT),
                        "--root",
                        str(release),
                        "--output",
                        str(output),
                    ],
                    cwd=REPO_ROOT,
                    check=False,
                    capture_output=True,
                    text=True,
                )
                self.assertEqual(completed.returncode, 0, completed.stderr)

            self.assertEqual(first.read_bytes(), second.read_bytes())
            inventory = json.loads(first.read_text(encoding="utf-8"))
            self.assertEqual(inventory["file_count"], 2)
            self.assertEqual([item["path"] for item in inventory["files"]], ["a.m", "b.csv"])


if __name__ == "__main__":
    unittest.main()
