#!/usr/bin/env python3
"""Report whether every paper and appendix target is present and verified."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--registry",
        type=Path,
        default=Path("code/config/replication_targets.json"),
    )
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--markdown", type=Path)
    parser.add_argument("--allow-incomplete", action="store_true")
    return parser.parse_args()


def inspect_target(target: dict, repo_root: Path) -> dict:
    artifacts = []
    for relative in target["required_artifacts"]:
        path = repo_root / relative
        artifacts.append({"path": relative, "exists": path.is_file()})

    verification_path = repo_root / target["required_artifacts"][-1]
    verification_pass = False
    verification_error = None
    if verification_path.is_file():
        try:
            verification = json.loads(verification_path.read_text(encoding="utf-8"))
            verification_pass = verification.get("pass") is True
            if not verification_pass:
                verification_error = "verification pass field is not true"
        except (OSError, json.JSONDecodeError) as exc:
            verification_error = f"invalid verification JSON: {exc}"

    all_artifacts = all(item["exists"] for item in artifacts)
    if all_artifacts and verification_pass:
        status = "verified"
    elif any(item["exists"] for item in artifacts):
        status = "unverified"
    else:
        status = "missing"
    return {
        "id": target["id"],
        "source": target["source"],
        "kind": target["kind"],
        "number": target["number"],
        "title": target["title"],
        "status": status,
        "artifacts": artifacts,
        "verification_pass": verification_pass,
        "verification_error": verification_error,
    }


def build_status(registry: dict, repo_root: Path) -> dict:
    targets = [inspect_target(target, repo_root) for target in registry["targets"]]
    counts = {
        status: sum(target["status"] == status for target in targets)
        for status in ("verified", "unverified", "missing")
    }
    return {
        "status_version": 1,
        "registry_schema_version": registry.get("schema_version"),
        "target_count": len(targets),
        "counts": counts,
        "complete": counts["verified"] == len(targets),
        "targets": targets,
    }


def write_markdown(path: Path, status: dict) -> None:
    lines = [
        "# Replication target status",
        "",
        f"- Complete: `{status['complete']}`",
        f"- Verified: `{status['counts']['verified']}` / `{status['target_count']}`",
        f"- Unverified: `{status['counts']['unverified']}`",
        f"- Missing: `{status['counts']['missing']}`",
        "",
        "| Target | Source | Type | Status | Missing artifacts |",
        "| --- | --- | --- | --- | --- |",
    ]
    for target in status["targets"]:
        missing = [item["path"] for item in target["artifacts"] if not item["exists"]]
        lines.append(
            f"| `{target['id']}` | `{target['source']}` | `{target['kind']}` | "
            f"`{target['status']}` | {', '.join(missing)} |"
        )
    lines.append("")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    args = parse_args()
    try:
        registry = json.loads(args.registry.read_text(encoding="utf-8"))
        status = build_status(registry, args.repo_root)
    except (OSError, json.JSONDecodeError, KeyError, TypeError) as exc:
        print(f"Unable to check replication targets: {exc}", file=sys.stderr)
        return 2

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(
        json.dumps(status, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    if args.markdown:
        write_markdown(args.markdown, status)
    if status["complete"]:
        print(f"All {status['target_count']} replication targets are verified.")
        return 0
    print(
        f"Replication incomplete: {status['counts']['verified']} of "
        f"{status['target_count']} targets verified.",
        file=sys.stderr,
    )
    return 0 if args.allow_incomplete else 1


if __name__ == "__main__":
    raise SystemExit(main())
