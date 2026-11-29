#!/usr/bin/env python3
"""Validate executor-supplied download provenance without reading data rows."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from datetime import date
from pathlib import Path, PurePosixPath
from typing import Any


PLACEHOLDER_RE = re.compile(r"FILL(?:_|\b)|PLACEHOLDER|TODO", re.I)
SECRET_KEY_RE = re.compile(
    r"password|passwd|secret|token|cookie|session|credential|api[_-]?key", re.I
)
SECRET_VALUE_RE = re.compile(
    r"(?:password|passwd|token|sessionid|api[_-]?key)\s*[=:]", re.I
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--metadata", type=Path, required=True)
    parser.add_argument("--inventory", type=Path, required=True)
    parser.add_argument(
        "--contracts", type=Path, default=Path("code/config/raw_contracts.json")
    )
    parser.add_argument("--output", type=Path, required=True)
    return parser.parse_args()


def file_sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def normalized_path(value: str) -> str:
    return value.replace("\\", "/").lstrip("./")


def has_safe_relative_path(value: str) -> bool:
    path = PurePosixPath(value.replace("\\", "/"))
    return bool(value) and not path.is_absolute() and ".." not in path.parts


def find_sensitive_content(value: Any, location: str = "root") -> list[str]:
    errors: list[str] = []
    if isinstance(value, dict):
        for key, child in value.items():
            child_location = f"{location}.{key}"
            if SECRET_KEY_RE.search(str(key)):
                errors.append(f"prohibited sensitive key at {child_location}")
            errors.extend(find_sensitive_content(child, child_location))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            errors.extend(find_sensitive_content(child, f"{location}[{index}]"))
    elif isinstance(value, str) and SECRET_VALUE_RE.search(value):
        errors.append(f"possible credential value at {location}")
    return errors


def find_placeholder_content(value: Any, location: str = "root") -> list[str]:
    errors: list[str] = []
    if isinstance(value, dict):
        for key, child in value.items():
            errors.extend(find_placeholder_content(child, f"{location}.{key}"))
    elif isinstance(value, list):
        for index, child in enumerate(value):
            errors.extend(find_placeholder_content(child, f"{location}[{index}]"))
    elif isinstance(value, str) and PLACEHOLDER_RE.search(value):
        errors.append(f"unresolved placeholder at {location}")
    return errors


def valid_iso_date(value: Any) -> bool:
    if not isinstance(value, str):
        return False
    try:
        date.fromisoformat(value)
    except ValueError:
        return False
    return True


def validate_source(
    source: dict[str, Any],
    contract: dict[str, Any],
    inventory_paths: set[str],
) -> tuple[list[str], set[str]]:
    identifier = contract["id"]
    errors: list[str] = []
    used_paths: set[str] = set()
    required_text = (
        "provider",
        "provider_dataset",
        "retrieval_date",
        "source_vintage",
        "export_format",
    )
    for field in required_text:
        value = source.get(field)
        if not isinstance(value, str) or not value.strip() or PLACEHOLDER_RE.search(value):
            errors.append(f"{identifier}: {field} is missing or still a placeholder")
    if source.get("retrieval_date") and not valid_iso_date(source["retrieval_date"]):
        errors.append(f"{identifier}: retrieval_date must be YYYY-MM-DD")
    if not isinstance(source.get("query_filters"), dict):
        errors.append(f"{identifier}: query_filters must be a JSON object")
    if not isinstance(source.get("requested_coverage"), dict):
        errors.append(f"{identifier}: requested_coverage must be a JSON object")

    local_files = source.get("local_files")
    if not isinstance(local_files, list) or not local_files:
        errors.append(f"{identifier}: local_files must be a nonempty list")
        return errors, used_paths
    prefix = normalized_path(contract["path_prefix"]).rstrip("/") + "/"
    for raw_path in local_files:
        if not isinstance(raw_path, str) or not has_safe_relative_path(raw_path):
            errors.append(f"{identifier}: unsafe local file path {raw_path!r}")
            continue
        path = normalized_path(raw_path)
        if PLACEHOLDER_RE.search(path):
            errors.append(f"{identifier}: local file path is still a placeholder: {path}")
            continue
        if not path.startswith(prefix):
            errors.append(
                f"{identifier}: local file is outside {contract['path_prefix']}: {path}"
            )
        if path not in inventory_paths:
            errors.append(f"{identifier}: local file is absent from inventory: {path}")
        used_paths.add(path)
    if len(used_paths) != len(local_files):
        errors.append(f"{identifier}: local_files contains duplicates or invalid paths")
    return errors, used_paths


def validate(
    metadata: dict[str, Any], inventory: dict[str, Any], contracts: dict[str, Any]
) -> dict[str, Any]:
    errors = find_sensitive_content(metadata) + find_placeholder_content(metadata)
    if metadata.get("schema_version") != 1:
        errors.append("metadata schema_version must equal 1")
    commit = metadata.get("git_commit")
    if not isinstance(commit, str) or not re.fullmatch(r"[0-9a-f]{40}", commit):
        errors.append("git_commit must be a full 40-character lowercase SHA")
    inventory_commit = inventory.get("git_commit")
    if commit != inventory_commit:
        errors.append("download metadata git_commit does not match the inventory")
    if inventory.get("git_tracked_worktree_clean") is not True:
        errors.append("inventory was not generated from a clean tracked worktree")

    contract_map = {item["id"]: item for item in contracts["sources"]}
    source_items = metadata.get("sources")
    if not isinstance(source_items, list):
        source_items = []
        errors.append("sources must be a list")
    source_ids = [item.get("id") for item in source_items if isinstance(item, dict)]
    if len(source_ids) != len(set(source_ids)):
        errors.append("source IDs must be unique")
    missing_ids = sorted(set(contract_map) - set(source_ids))
    extra_ids = sorted(set(source_ids) - set(contract_map))
    if missing_ids:
        errors.append(f"missing source metadata: {missing_ids}")
    if extra_ids:
        errors.append(f"unknown source metadata: {extra_ids}")

    inventory_paths = {
        normalized_path(str(dataset.get("path", "")))
        for dataset in inventory.get("datasets", [])
        if dataset.get("path")
    }
    used_paths: set[str] = set()
    source_reports = []
    for source in source_items:
        if not isinstance(source, dict) or source.get("id") not in contract_map:
            continue
        source_errors, source_paths = validate_source(
            source, contract_map[source["id"]], inventory_paths
        )
        overlap = sorted(used_paths & source_paths)
        if overlap:
            overlap_error = (
                f"{source['id']}: files already assigned to another source: {overlap}"
            )
            source_errors.append(overlap_error)
        errors.extend(source_errors)
        used_paths.update(source_paths)
        source_reports.append(
            {
                "id": source["id"],
                "local_file_count": len(source_paths),
                "pass": not source_errors,
                "errors": source_errors,
            }
        )
    unassigned = sorted(inventory_paths - used_paths)
    if unassigned:
        errors.append(f"inventory files not assigned to a source: {unassigned}")

    privacy = inventory.get("privacy", {})
    if privacy.get("contains_input_observations") is not False:
        errors.append("inventory lacks the no-observations privacy declaration")
    if privacy.get("contains_sample_values") is not False:
        errors.append("inventory lacks the no-sample-values privacy declaration")

    return {
        "validation_version": 1,
        "metadata_schema_version": metadata.get("schema_version"),
        "inventory_id": inventory.get("inventory_id"),
        "git_commit": commit,
        "inventory_git_commit": inventory_commit,
        "source_count": len(source_items),
        "inventory_file_count": len(inventory_paths),
        "assigned_file_count": len(used_paths),
        "sources": source_reports,
        "errors": errors,
        "pass": not errors,
    }


def main() -> int:
    args = parse_args()
    try:
        metadata = json.loads(args.metadata.read_text(encoding="utf-8"))
        inventory = json.loads(args.inventory.read_text(encoding="utf-8"))
        contracts = json.loads(args.contracts.read_text(encoding="utf-8"))
        result = validate(metadata, inventory, contracts)
        result["metadata_sha256"] = file_sha256(args.metadata)
    except (OSError, json.JSONDecodeError, KeyError, TypeError) as exc:
        print(f"Download metadata validation could not start: {exc}", file=sys.stderr)
        return 2

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    if result["pass"]:
        print(
            "Download metadata matches the raw inventory and contains no "
            "prohibited secret patterns."
        )
        return 0
    print("Download metadata validation failed; review the validation JSON.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
