import hashlib
import importlib.util
import json
import tempfile
import unittest
from pathlib import Path


REPOSITORY = Path(__file__).resolve().parents[1]
MODULE_PATH = REPOSITORY / "code" / "python" / "build_author_compat.py"
SPEC = importlib.util.spec_from_file_location("build_author_compat", MODULE_PATH)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class AuthorCompatibilityPatchTest(unittest.TestCase):
    def test_patch_is_deterministic_and_preserves_source(self):
        source = REPOSITORY / "scs-og-code" / "SCS_L1L2est.m"
        original = source.read_bytes()
        original_hash = hashlib.sha256(original).hexdigest()

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            first = MODULE.build(
                source,
                root / "one" / "SCS_L1L2est.m",
                root / "one.json",
                root / "one.patch",
            )
            second = MODULE.build(
                source,
                root / "two" / "SCS_L1L2est.m",
                root / "two.json",
                root / "two.patch",
            )
            first_output = (root / "one" / "SCS_L1L2est.m").read_bytes()
            second_output = (root / "two" / "SCS_L1L2est.m").read_bytes()

            self.assertEqual(first_output, second_output)
            self.assertEqual(first["output_sha256"], second["output_sha256"])
            self.assertEqual(first["patch_version"], 2)
            self.assertEqual(len(first["transformations"]), 4)
            self.assertIn(
                b"function [estimates] = SCS_L1L2est(", first_output
            )
            self.assertIn(b"estimates = p;", first_output)
            self.assertEqual(first_output.count(b"estimates = p;"), 2)
            self.assertIn(b"p.L2_standard_error_paths = se;", first_output)
            self.assertIn(
                b"p.optimal_model_L2.standard_errors = se(:, iL2opt);",
                first_output,
            )
            self.assertIn(b"if p.plot_objective", first_output)

        self.assertEqual(source.read_bytes(), original)
        self.assertEqual(hashlib.sha256(source.read_bytes()).hexdigest(), original_hash)

    def test_checked_in_manifest_matches_generated_patch(self):
        manifest_path = (
            REPOSITORY / "data" / "manifests" / "author_compat_patch.json"
        )
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        self.assertEqual(manifest["patch_version"], 2)
        patch_path = REPOSITORY / "data" / "manifests" / "author_compat.patch"

        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            generated = MODULE.build(
                REPOSITORY / manifest["source_path"],
                root / "SCS_L1L2est.m",
                root / "manifest.json",
                root / "author_compat.patch",
            )
            self.assertEqual(generated["output_sha256"], manifest["output_sha256"])
            self.assertEqual(
                (root / "author_compat.patch").read_text(encoding="utf-8"),
                patch_path.read_text(encoding="utf-8"),
            )


if __name__ == "__main__":
    unittest.main()
