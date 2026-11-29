#!/usr/bin/env python3
"""Build an auditable MATLAB compatibility copy without editing author code."""

from __future__ import annotations

import argparse
import difflib
import hashlib
import json
from pathlib import Path


EXPECTED_SOURCE_SHA256 = (
    "74304db82004dc986e100579622510d2233d558d89923795829b547d7fa0081c"
)
PATCH_VERSION = 2


def sha256_bytes(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def replace_once(source: bytes, old: bytes, new: bytes, name: str) -> bytes:
    count = source.count(old)
    if count != 1:
        raise ValueError(
            f"Patch anchor {name!r} must occur exactly once; found {count}."
        )
    return source.replace(old, new, 1)


def build_compat_source(source: bytes) -> tuple[bytes, list[dict[str, str]]]:
    source_hash = sha256_bytes(source)
    if source_hash != EXPECTED_SOURCE_SHA256:
        raise ValueError(
            "Refusing to patch an unknown SCS_L1L2est.m release: "
            f"expected {EXPECTED_SOURCE_SHA256}, found {source_hash}."
        )
    newline = b"\r\n" if b"\r\n" in source else b"\n"
    changes: list[dict[str, str]] = []

    old = b"function [estimates] = SCS_L2est("
    new = b"function [estimates] = SCS_L1L2est("
    patched = replace_once(source, old, new, "top-level function declaration")
    changes.append(
        {
            "id": "function_name",
            "purpose": "Make the top-level function name match its filename and caller.",
        }
    )

    l2_anchor = (
        b"p.optimal_model_L2.SR = mean(z) / std(z) * sqrt(p.freq);" + newline
    )
    l2_instrumentation = newline.join(
        [
            b"p.L2_kappa_grid = x;",
            b"p.L2_penalty_grid = l;",
            b"p.L2_degrees_of_freedom = df;",
            b"p.L2_cv_folds = objL2_folds;",
            b"p.L2_standard_error_paths = se;",
            b"p.optimal_model_L2.standard_errors = se(:, iL2opt);",
            b"",
        ]
    )
    patched = replace_once(
        patched,
        l2_anchor,
        l2_anchor + l2_instrumentation,
        "L2 output instrumentation",
    )
    changes.append(
        {
            "id": "l2_output_instrumentation",
            "purpose": "Expose already-computed L2 grids, degrees of freedom, CV folds, and standard errors.",
        }
    )

    l1_anchor = b"p.R2oos_bias_se_L1L2 = std(bias)/sqrt(p.kfold);" + newline
    l1_instrumentation = newline.join(
        [
            b"p.L1_nonzero_grid = L1range;",
            b"p.L1L2_cv_objective = cv_test;",
            b"p.L1L2_cv_standard_error = cv_test_se;",
            b"p.L1L2_cv_folds = cv_folds;",
            b"p.L1L2_cv_coefficients_at_selected_l2 = cv_phi(cv_L2pen, :);",
            b"p.optimal_model_L1L2.l1_grid_index = cv_L1pen;",
            b"p.optimal_model_L1L2.l2_grid_index = cv_L2pen;",
            b"p.optimal_model_L1L2.nonzero_count = L1range(cv_L1pen);",
            b"p.optimal_model_L1L2.kappa = x(cv_L2pen);",
            b"p.optimal_model_L1L2.objective = p.R2oos_L1L2;",
            b"p.optimal_model_L1L2.selection_bias = p.R2oos_bias_L1L2;",
            b"p.optimal_model_L1L2.selection_bias_se = p.R2oos_bias_se_L1L2;",
            b"estimates = p;",
            b"",
        ]
    )
    patched = replace_once(
        patched,
        l1_anchor,
        l1_anchor + l1_instrumentation,
        "L1/L2 output instrumentation",
    )
    changes.append(
        {
            "id": "l1l2_output_instrumentation",
            "purpose": "Return already-computed L1/L2 surfaces, selected indices, and fold coefficients.",
        }
    )

    plot_anchor = (
        b"%% Plot L1/L2 countour map"
        + newline
        + b"hL1L2Map = plot_L1L2map(x, L1range, cv_test, "
        + b"'elasticnet_contour', p);"
        + newline
    )
    plot_replacement = newline.join(
        [
            b"%% Plot L1/L2 contour map only when plotting is requested",
            b"if p.plot_objective",
            b"    plot_L1L2map(x, L1range, cv_test, 'elasticnet_contour', p);",
            b"end",
            b"",
        ]
    )
    patched = replace_once(
        patched,
        plot_anchor,
        plot_replacement,
        "headless plotting guard",
    )
    changes.append(
        {
            "id": "headless_plot_guard",
            "purpose": "Honor the existing plot_objective flag without changing numerical calls.",
        }
    )
    return patched, changes


def unified_diff(source: bytes, patched: bytes) -> str:
    source_lines = source.decode("ascii").replace("\r\n", "\n").splitlines(True)
    patched_lines = patched.decode("ascii").replace("\r\n", "\n").splitlines(True)
    return "".join(
        difflib.unified_diff(
            source_lines,
            patched_lines,
            fromfile="scs-og-code/SCS_L1L2est.m",
            tofile="data/interim/author_compat/SCS_L1L2est.m",
            n=0,
        )
    )


def build(
    source_path: Path,
    output_path: Path,
    manifest_path: Path,
    diff_path: Path,
) -> dict[str, object]:
    source = source_path.read_bytes()
    patched, changes = build_compat_source(source)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    diff_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(patched)
    diff_path.write_text(unified_diff(source, patched), encoding="utf-8")

    manifest: dict[str, object] = {
        "schema_version": 1,
        "patch_version": PATCH_VERSION,
        "source_path": source_path.as_posix(),
        "source_sha256": sha256_bytes(source),
        "output_path": output_path.as_posix(),
        "output_sha256": sha256_bytes(patched),
        "source_line_endings": "CRLF" if b"\r\n" in source else "LF",
        "output_line_endings": "CRLF" if b"\r\n" in patched else "LF",
        "transformations": changes,
    }
    manifest_path.write_text(
        json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    return manifest


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--source", type=Path, default=Path("scs-og-code/SCS_L1L2est.m")
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("data/interim/author_compat/SCS_L1L2est.m"),
    )
    parser.add_argument(
        "--manifest",
        type=Path,
        default=Path("data/manifests/author_compat_patch.json"),
    )
    parser.add_argument(
        "--diff",
        type=Path,
        default=Path("data/manifests/author_compat.patch"),
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    manifest = build(args.source, args.output, args.manifest, args.diff)
    print(
        "Built author compatibility copy "
        f"{manifest['output_path']} ({manifest['output_sha256']})."
    )


if __name__ == "__main__":
    main()
