#!/usr/bin/env python3
"""Compare patched-author MATLAB outputs with published Main Table 1."""

from __future__ import annotations

import argparse
import csv
import hashlib
import json
import math
import sys
from pathlib import Path
from typing import Any


DEFAULT_CONFIG = Path("code/config/published_main_table_01.json")
DEFAULT_RAW = Path("results/author_benchmark/anomaly50_daily_l1l2_raw.json")
DEFAULT_PC = Path("results/author_benchmark/anomaly50_daily_l1l2_pc.json")
DEFAULT_OUTPUT = Path("results/main/table_01")


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    parser.add_argument("--raw", type=Path, default=DEFAULT_RAW)
    parser.add_argument("--pc", type=Path, default=DEFAULT_PC)
    parser.add_argument("--output-dir", type=Path, default=DEFAULT_OUTPUT)
    return parser.parse_args()


def read_json(path: Path) -> dict[str, Any]:
    value = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise ValueError(f"Expected a JSON object in {path}.")
    return value


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def flatten_numbers(value: Any) -> list[float]:
    if isinstance(value, list):
        result: list[float] = []
        for item in value:
            result.extend(flatten_numbers(item))
        return result
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError(f"Expected numeric MATLAB JSON output, found {value!r}.")
    number = float(value)
    if not math.isfinite(number):
        raise ValueError("MATLAB JSON output contains a non-finite number.")
    return [number]


def flatten_labels(value: Any) -> list[str]:
    if isinstance(value, list):
        result: list[str] = []
        for item in value:
            result.extend(flatten_labels(item))
        return result
    if not isinstance(value, str) or not value:
        raise ValueError(f"Expected a nonempty factor label, found {value!r}.")
    return [value]


def within_published_rounding(
    observed: float, published: float, half_width: float
) -> bool:
    return abs(observed - published) <= half_width


def verify_panel(
    specification: dict[str, Any],
    report: dict[str, Any],
    half_width: float,
) -> dict[str, Any]:
    expected_case = specification["case_id"]
    actual_case = report.get("case_id")
    if actual_case != expected_case:
        raise ValueError(
            f"Panel {specification['id']} expected case {expected_case}, "
            f"found {actual_case}."
        )
    if report.get("result_status") != "patched_author_code":
        raise ValueError(
            f"Case {actual_case} is not labeled patched_author_code."
        )

    l2 = report["result"]["l2"]
    labels = flatten_labels(l2["factor_labels"])
    coefficients = flatten_numbers(l2["optimal"]["coefficients"])
    t_statistics = flatten_numbers(l2["absolute_t_statistics"])
    expected_count = specification["expected_factor_count"]
    if not (len(labels) == len(coefficients) == len(t_statistics) == expected_count):
        raise ValueError(
            f"Case {actual_case} expected {expected_count} aligned factors; found "
            f"{len(labels)} labels, {len(coefficients)} coefficients, and "
            f"{len(t_statistics)} t-statistics."
        )
    if len(labels) != len(set(labels)):
        raise ValueError(f"Case {actual_case} has duplicate factor labels.")

    positions = {label: index for index, label in enumerate(labels)}
    published_rows = specification["published_rows"]
    published_ids = [row["factor_id"] for row in published_rows]
    missing = [factor_id for factor_id in published_ids if factor_id not in positions]
    if missing:
        raise ValueError(f"Case {actual_case} is missing factors: {missing}.")

    top_indices = sorted(
        range(len(labels)), key=lambda index: (-t_statistics[index], index)
    )[: len(published_rows)]
    observed_top_ids = [labels[index] for index in top_indices]
    top_set_pass = set(observed_top_ids) == set(published_ids)

    comparison = specification["coefficient_comparison"]
    if comparison not in {"signed", "absolute"}:
        raise ValueError(f"Unsupported coefficient comparison: {comparison}.")

    rows = []
    for rank, published in enumerate(published_rows, start=1):
        index = positions[published["factor_id"]]
        observed_coefficient = coefficients[index]
        published_coefficient = float(published["coefficient"])
        if comparison == "absolute":
            coefficient_for_comparison = abs(observed_coefficient)
            published_for_comparison = abs(published_coefficient)
        else:
            coefficient_for_comparison = observed_coefficient
            published_for_comparison = published_coefficient
        coefficient_pass = within_published_rounding(
            coefficient_for_comparison, published_for_comparison, half_width
        )
        t_statistic_pass = within_published_rounding(
            t_statistics[index],
            float(published["absolute_t_statistic"]),
            half_width,
        )
        rows.append(
            {
                "panel": specification["id"],
                "published_rank": rank,
                "factor_id": published["factor_id"],
                "paper_label": published["label"],
                "published_coefficient": published_coefficient,
                "observed_coefficient": observed_coefficient,
                "coefficient_comparison": comparison,
                "coefficient_pass": coefficient_pass,
                "published_absolute_t_statistic": float(
                    published["absolute_t_statistic"]
                ),
                "observed_absolute_t_statistic": t_statistics[index],
                "t_statistic_pass": t_statistic_pass,
                "in_observed_top_set": published["factor_id"] in observed_top_ids,
            }
        )

    return {
        "id": specification["id"],
        "case_id": actual_case,
        "coefficient_comparison": comparison,
        "expected_factor_count": expected_count,
        "observed_top_factor_ids": observed_top_ids,
        "published_top_factor_ids": published_ids,
        "top_set_pass": top_set_pass,
        "rows": rows,
        "pass": top_set_pass
        and all(
            row["coefficient_pass"] and row["t_statistic_pass"] for row in rows
        ),
    }


def verify_table(
    config: dict[str, Any],
    reports: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    panels = config["panels"]
    if {panel["id"] for panel in panels} != {"raw", "pc"}:
        raise ValueError("Main Table 1 config must define raw and pc panels.")
    half_width = float(config["comparison_half_width"])
    if half_width <= 0:
        raise ValueError("comparison_half_width must be positive.")

    verified_panels = [
        verify_panel(panel, reports[panel["id"]], half_width) for panel in panels
    ]
    commits = {report.get("git_commit") for report in reports.values()}
    author_hashes = {
        report.get("author_release_sha256") for report in reports.values()
    }
    patch_hashes = {
        report.get("compatibility_patch", {}).get("output_sha256")
        for report in reports.values()
    }
    provenance = {
        "same_git_commit": len(commits) == 1 and None not in commits,
        "same_author_release": len(author_hashes) == 1 and None not in author_hashes,
        "same_compatibility_patch": len(patch_hashes) == 1
        and None not in patch_hashes,
        "git_commits": sorted(value for value in commits if value is not None),
        "author_release_sha256": sorted(
            value for value in author_hashes if value is not None
        ),
        "compatibility_output_sha256": sorted(
            value for value in patch_hashes if value is not None
        ),
    }
    provenance_pass = all(
        provenance[key]
        for key in (
            "same_git_commit",
            "same_author_release",
            "same_compatibility_patch",
        )
    )
    return {
        "verification_version": 1,
        "target_id": config["target_id"],
        "title": config["title"],
        "source": config["source"],
        "published_decimals": config["published_decimals"],
        "comparison_half_width": half_width,
        "provenance": provenance,
        "panels": verified_panels,
        "pass": provenance_pass and all(panel["pass"] for panel in verified_panels),
    }


def write_outputs(
    output_dir: Path,
    verification: dict[str, Any],
    source_paths: dict[str, Path],
) -> None:
    output_dir.mkdir(parents=True, exist_ok=True)
    rows = [
        row
        for panel in verification["panels"]
        for row in panel["rows"]
    ]
    data = {
        "schema_version": 1,
        "target_id": verification["target_id"],
        "source_reports": {
            panel: {"file": path.name, "sha256": sha256_file(path)}
            for panel, path in source_paths.items()
        },
        "rows": rows,
    }
    (output_dir / "data.json").write_text(
        json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (output_dir / "verification.json").write_text(
        json.dumps(verification, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )

    columns = [
        "panel",
        "published_rank",
        "factor_id",
        "paper_label",
        "published_coefficient",
        "observed_coefficient",
        "coefficient_comparison",
        "coefficient_pass",
        "published_absolute_t_statistic",
        "observed_absolute_t_statistic",
        "t_statistic_pass",
        "in_observed_top_set",
    ]
    with (output_dir / "table.csv").open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=columns)
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    args = parse_args()
    try:
        config = read_json(args.config)
        source_paths = {"raw": args.raw, "pc": args.pc}
        reports = {panel: read_json(path) for panel, path in source_paths.items()}
        verification = verify_table(config, reports)
        write_outputs(args.output_dir, verification, source_paths)
    except (OSError, json.JSONDecodeError, KeyError, TypeError, ValueError) as exc:
        print(f"Unable to verify Main Table 1: {exc}", file=sys.stderr)
        return 2

    status = "PASS" if verification["pass"] else "FAIL"
    print(f"Main Table 1 verification: {status}")
    return 0 if verification["pass"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
