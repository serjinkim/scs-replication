#!/usr/bin/env python3
"""Validate a metadata-only raw inventory against versioned source contracts."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument(
        "--contracts", type=Path, default=Path("code/config/raw_contracts.json")
    )
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--markdown", type=Path)
    return parser.parse_args()


def normalized_columns(dataset: dict) -> dict[str, str]:
    result: dict[str, str] = {}
    for column in dataset.get("columns", []):
        name = str(column.get("name", "")).strip()
        if name:
            result[name.casefold()] = name
    return result


def matches_prefix(dataset: dict, prefix: str) -> bool:
    normalized_path = str(dataset.get("path", "")).replace("\\", "/")
    normalized_prefix = prefix.replace("\\", "/").strip("/") + "/"
    return normalized_prefix in normalized_path.lstrip("/")


def validate_contract(contract: dict, datasets: list[dict]) -> dict:
    matched = [
        dataset
        for dataset in datasets
        if matches_prefix(dataset, contract["path_prefix"])
    ]
    required = [str(name) for name in contract.get("required_columns", [])]
    source_reports = []
    for dataset in matched:
        observed = normalized_columns(dataset)
        missing = [name for name in required if name.casefold() not in observed]
        source_reports.append(
            {
                "source": dataset.get("source"),
                "format": dataset.get("format"),
                "observed_column_count": dataset.get("column_count"),
                "missing_required_columns": missing,
                "required_columns_pass": not missing,
            }
        )

    missing_source = not matched
    multiplicity_failure = not contract.get("allow_multiple", False) and len(matched) > 1
    required_failure = any(not item["required_columns_pass"] for item in source_reports)
    structural_pass = not (missing_source or multiplicity_failure or required_failure)
    state = contract["contract_state"]
    ready = structural_pass and state == "strict"

    return {
        "id": contract["id"],
        "contract_state": state,
        "path_prefix": contract["path_prefix"],
        "matched_source_count": len(matched),
        "allow_multiple": contract.get("allow_multiple", False),
        "missing_source": missing_source,
        "multiplicity_failure": multiplicity_failure,
        "required_columns": required,
        "sources": source_reports,
        "structural_pass": structural_pass,
        "ready_for_ingestion": ready,
    }


def validate(manifest: dict, contracts: dict) -> dict:
    source_reports = [
        validate_contract(contract, manifest.get("datasets", []))
        for contract in contracts["sources"]
    ]
    privacy = manifest.get("privacy", {})
    privacy_pass = (
        privacy.get("contains_input_observations") is False
        and privacy.get("contains_sample_values") is False
    )
    structural_pass = (
        not manifest.get("discovery_errors")
        and not manifest.get("inspection_errors")
        and privacy_pass
        and all(source["structural_pass"] for source in source_reports)
    )
    pending = [
        source["id"]
        for source in source_reports
        if source["contract_state"] != "strict"
    ]
    return {
        "validation_version": 1,
        "manifest_version": manifest.get("manifest_version"),
        "inventory_id": manifest.get("inventory_id"),
        "contract_schema_version": contracts.get("schema_version"),
        "manifest_mode": manifest.get("mode"),
        "structural_pass": structural_pass,
        "ready_for_ingestion": structural_pass and not pending,
        "pending_contract_review": pending,
        "manifest_discovery_errors": manifest.get("discovery_errors", []),
        "manifest_inspection_errors": manifest.get("inspection_errors", []),
        "privacy_declaration": privacy,
        "privacy_pass": privacy_pass,
        "sources": source_reports,
    }


def write_markdown(path: Path, result: dict) -> None:
    lines = [
        "# Raw contract validation",
        "",
        f"- Inventory ID: `{result['inventory_id']}`",
        f"- Privacy declaration pass: `{result['privacy_pass']}`",
        f"- Structural pass: `{result['structural_pass']}`",
        f"- Ready for ingestion: `{result['ready_for_ingestion']}`",
        f"- Pending contract review: `{', '.join(result['pending_contract_review'])}`",
        "",
        "This report contains schema metadata only and no input observations.",
        "",
        "| Source | State | Matches | Structure | Ready | Missing columns |",
        "| --- | --- | ---: | --- | --- | --- |",
    ]
    for source in result["sources"]:
        missing = sorted(
            {
                column
                for item in source["sources"]
                for column in item["missing_required_columns"]
            }
        )
        lines.append(
            f"| `{source['id']}` | `{source['contract_state']}` | "
            f"{source['matched_source_count']} | `{source['structural_pass']}` | "
            f"`{source['ready_for_ingestion']}` | {', '.join(missing)} |"
        )
    lines.append("")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    args = parse_args()
    try:
        manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
        contracts = json.loads(args.contracts.read_text(encoding="utf-8"))
        result = validate(manifest, contracts)
    except (OSError, json.JSONDecodeError, KeyError, TypeError) as exc:
        print(f"Contract validation could not start: {exc}", file=sys.stderr)
        return 2

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    if args.markdown:
        write_markdown(args.markdown, result)
    if not result["structural_pass"]:
        print("Raw inventory violates one or more structural contracts.", file=sys.stderr)
        return 1
    if result["pending_contract_review"]:
        print("Structure passes; provisional contracts still require review.")
    else:
        print("Raw inventory is structurally ready for ingestion.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
