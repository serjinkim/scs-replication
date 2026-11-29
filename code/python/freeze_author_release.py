#!/usr/bin/env python3
"""Create a deterministic checksum inventory for the author release tree."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path


IGNORED_NAMES = {".DS_Store"}


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def build_inventory(root: Path) -> dict:
    if not root.is_dir():
        raise ValueError(f"author release directory does not exist: {root}")
    entries = []
    aggregate = hashlib.sha256()
    files = sorted(
        path
        for path in root.rglob("*")
        if path.is_file() and path.name not in IGNORED_NAMES and "__pycache__" not in path.parts
    )
    for path in files:
        relative = path.relative_to(root).as_posix()
        checksum = sha256_file(path)
        size = path.stat().st_size
        entries.append({"path": relative, "size_bytes": size, "sha256": checksum})
        aggregate.update(f"{checksum}  {relative}\n".encode("utf-8"))
    return {
        "inventory_version": 1,
        "root": root.as_posix(),
        "file_count": len(entries),
        "aggregate_sha256": aggregate.hexdigest(),
        "files": entries,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path("scs-og-code"))
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    inventory = build_inventory(args.root)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(inventory, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(
        f"Inventoried {inventory['file_count']} files; aggregate SHA-256 "
        f"{inventory['aggregate_sha256']}."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
