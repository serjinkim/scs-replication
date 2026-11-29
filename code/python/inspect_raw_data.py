#!/usr/bin/env python3
"""Create commit-safe structural manifests for local research data.

The program streams CSV-like files, including gzip and zip archives, and emits
metadata only. It never writes input observations or sample values to the
manifest. Schema mode samples each table; full mode streams the first detected
table to obtain complete counts and date coverage. Each manifest has a stable
inventory ID, and each delimited table has an exact header fingerprint.
"""

from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
import io
import json
import platform
import re
import subprocess
import sys
import zipfile
from contextlib import contextmanager
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterator, TextIO


SUPPORTED_SUFFIXES = (".csv", ".csv.gz", ".tsv", ".txt", ".zip")
MISSING_TOKENS = {"", ".", "na", "n/a", "nan", "null", "none", "-99.99", "-999"}
DATE_NAME_RE = re.compile(r"(^|_)(date|dt|datadate|rdq|linkdt|linkenddt)($|_)", re.I)


@dataclass(frozen=True)
class Source:
    path: Path
    member: str | None = None

    @property
    def display_name(self) -> str:
        if self.member:
            return f"{self.path.as_posix()}::{self.member}"
        return self.path.as_posix()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--roots", nargs="+", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--markdown", type=Path)
    parser.add_argument("--mode", choices=("schema", "full"), default="schema")
    parser.add_argument("--sample-rows", type=int, default=10_000)
    parser.add_argument("--hash", action="store_true", dest="compute_hash")
    parser.add_argument(
        "--require-clean",
        action="store_true",
        help="Refuse to run when tracked Git files have uncommitted changes.",
    )
    args = parser.parse_args()
    if args.sample_rows <= 0:
        parser.error("--sample-rows must be positive")
    return args


def is_supported(path_or_name: str) -> bool:
    name = path_or_name.lower()
    return any(name.endswith(suffix) for suffix in SUPPORTED_SUFFIXES)


def discover_sources(roots: list[Path]) -> tuple[list[Source], list[str]]:
    sources: list[Source] = []
    errors: list[str] = []
    for root in roots:
        if not root.exists():
            errors.append(f"root does not exist: {root}")
            continue
        files = sorted(path for path in root.rglob("*") if path.is_file() and is_supported(path.name))
        for path in files:
            if path.name.lower().endswith(".zip"):
                try:
                    with zipfile.ZipFile(path) as archive:
                        members = [
                            info.filename
                            for info in archive.infolist()
                            if not info.is_dir()
                            and is_supported(info.filename)
                            and not info.filename.lower().endswith(".zip")
                        ]
                    if not members:
                        errors.append(f"zip has no supported tabular members: {path}")
                    sources.extend(Source(path, member) for member in sorted(members))
                except (OSError, zipfile.BadZipFile) as exc:
                    errors.append(f"cannot read zip {path}: {exc}")
            else:
                sources.append(Source(path))
    return sources, errors


@contextmanager
def open_text(source: Source) -> Iterator[TextIO]:
    if source.member:
        with zipfile.ZipFile(source.path) as archive:
            with archive.open(source.member, "r") as raw:
                with io.TextIOWrapper(raw, encoding="utf-8-sig", errors="replace", newline="") as text:
                    yield text
        return
    if source.path.name.lower().endswith(".gz"):
        with gzip.open(source.path, "rt", encoding="utf-8-sig", errors="replace", newline="") as text:
            yield text
        return
    with source.path.open("r", encoding="utf-8-sig", errors="replace", newline="") as text:
        yield text


def file_sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def canonical_sha256(value: object) -> str:
    encoded = json.dumps(
        value, ensure_ascii=False, separators=(",", ":"), sort_keys=True
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def git_state() -> tuple[str | None, bool | None]:
    try:
        commit = subprocess.run(
            ["git", "rev-parse", "HEAD"],
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()
        status = subprocess.run(
            ["git", "status", "--porcelain", "--untracked-files=no"],
            check=True,
            capture_output=True,
            text=True,
        ).stdout
    except (OSError, subprocess.CalledProcessError):
        return None, None
    return commit, not bool(status.strip())


def compression_name(source: Source) -> str:
    if source.member:
        return "zip"
    if source.path.name.lower().endswith(".gz"):
        return "gzip"
    return "none"


def default_delimiter(source: Source) -> str:
    name = source.member or source.path.name
    return "\t" if name.lower().endswith(".tsv") else ","


def sniff_delimiter(lines: list[str], fallback: str) -> str:
    sample = "".join(lines)
    try:
        return csv.Sniffer().sniff(sample, delimiters=",\t|;").delimiter
    except csv.Error:
        return fallback


def header_score(row: list[str], next_row: list[str] | None) -> float:
    if len(row) < 2:
        return -1.0
    stripped = [cell.strip() for cell in row]
    nonempty = [cell for cell in stripped if cell]
    if len(nonempty) < max(2, int(0.6 * len(stripped))):
        return -1.0
    unique_ratio = len(set(nonempty)) / len(nonempty)
    alpha_ratio = sum(bool(re.search(r"[A-Za-z_]", cell)) for cell in nonempty) / len(nonempty)
    shape_bonus = 1.0 if next_row is not None and len(next_row) == len(row) else 0.0
    return unique_ratio + alpha_ratio + shape_bonus


def locate_header(rows: list[list[str]]) -> tuple[int, list[str]]:
    best_index = -1
    best_score = -1.0
    for index, row in enumerate(rows):
        next_row = rows[index + 1] if index + 1 < len(rows) else None
        score = header_score(row, next_row)
        if score > best_score:
            best_index, best_score = index, score
    if best_index < 0 or best_score < 1.5:
        raise ValueError("no reliable tabular header detected in the first 80 parsed rows")
    return best_index, [cell.strip() for cell in rows[best_index]]


DATE_FORMATS = (
    (re.compile(r"^\d{4}-\d{2}-\d{2}$"), "%Y-%m-%d"),
    (re.compile(r"^\d{4}/\d{2}/\d{2}$"), "%Y/%m/%d"),
    (re.compile(r"^\d{1,2}/\d{1,2}/\d{4}$"), "%m/%d/%Y"),
    (re.compile(r"^\d{8}$"), "%Y%m%d"),
    (re.compile(r"^\d{6}$"), "%Y%m"),
    (re.compile(r"^\d{4}/\d{1,2}$"), "%Y/%m"),
    (re.compile(r"^\d{1,2}/\d{4}$"), "%m/%Y"),
)


def parse_date(value: str) -> tuple[datetime, str] | None:
    for pattern, fmt in DATE_FORMATS:
        if pattern.fullmatch(value):
            try:
                return datetime.strptime(value, fmt), fmt
            except ValueError:
                return None
    return None


def looks_like_int(value: str) -> bool:
    return bool(re.fullmatch(r"[+-]?\d+", value))


def looks_like_float(value: str) -> bool:
    try:
        float(value)
        return True
    except ValueError:
        return False


def new_column_stats(position: int, name: str) -> dict:
    return {
        "position": position,
        "name": name,
        "nonmissing_count": 0,
        "missing_token_counts": {},
        "observed_types": set(),
        "date_formats": set(),
        "date_min": None,
        "date_max": None,
    }


def update_column(stats: dict, raw_value: str) -> None:
    value = raw_value.strip()
    lowered = value.lower()
    if lowered in MISSING_TOKENS:
        counts = stats["missing_token_counts"]
        counts[value] = counts.get(value, 0) + 1
        return

    stats["nonmissing_count"] += 1
    date_candidate = parse_date(value)
    is_named_date = bool(DATE_NAME_RE.search(stats["name"]))
    if date_candidate and (is_named_date or not looks_like_int(value)):
        parsed, fmt = date_candidate
        stats["observed_types"].add("date")
        stats["date_formats"].add(fmt)
        iso = parsed.date().isoformat()
        stats["date_min"] = iso if stats["date_min"] is None else min(stats["date_min"], iso)
        stats["date_max"] = iso if stats["date_max"] is None else max(stats["date_max"], iso)
    elif looks_like_int(value):
        stats["observed_types"].add("integer")
    elif looks_like_float(value):
        stats["observed_types"].add("float")
    else:
        stats["observed_types"].add("string")


def finalize_column(stats: dict) -> dict:
    observed = sorted(stats.pop("observed_types"))
    date_formats = sorted(stats.pop("date_formats"))
    if not observed:
        inferred = "all_missing"
    elif observed == ["float", "integer"]:
        inferred = "float"
    elif len(observed) == 1:
        inferred = observed[0]
    else:
        inferred = "mixed"
    stats["inferred_type"] = inferred
    stats["observed_types"] = observed
    stats["date_formats"] = date_formats
    return stats


def inspect_source(source: Source, mode: str, sample_rows: int, compute_hash: bool) -> dict:
    with open_text(source) as stream:
        prefix_lines = []
        for _ in range(120):
            line = stream.readline()
            if line == "":
                break
            prefix_lines.append(line)
        delimiter = sniff_delimiter(prefix_lines, default_delimiter(source))
        prefix_rows = list(csv.reader(prefix_lines, delimiter=delimiter))
        header_index, header = locate_header(prefix_rows[:80])
        column_stats = [new_column_stats(i + 1, name) for i, name in enumerate(header)]

        rows_scanned = 0
        malformed_rows = 0
        consecutive_malformed = 0
        ended_at_section_break = False

        def rows_after_header() -> Iterator[list[str]]:
            yield from prefix_rows[header_index + 1 :]
            yield from csv.reader(stream, delimiter=delimiter)

        for row in rows_after_header():
            if not any(cell.strip() for cell in row):
                if rows_scanned:
                    ended_at_section_break = True
                    break
                continue
            if len(row) != len(header):
                malformed_rows += 1
                consecutive_malformed += 1
                if rows_scanned and consecutive_malformed >= 5:
                    ended_at_section_break = True
                    break
                continue
            consecutive_malformed = 0
            for stats, value in zip(column_stats, row):
                update_column(stats, value)
            rows_scanned += 1
            if mode == "schema" and rows_scanned >= sample_rows:
                break

    result = {
        "format": "delimited_table",
        "source": source.display_name,
        "path": source.path.as_posix(),
        "archive_member": source.member,
        "file_size_bytes": source.path.stat().st_size,
        "compression": compression_name(source),
        "delimiter": {"\t": "tab", ",": "comma", "|": "pipe", ";": "semicolon"}.get(delimiter, delimiter),
        "header_parsed_row": header_index + 1,
        "schema_sha256": canonical_sha256(
            {"delimiter": delimiter, "columns": header}
        ),
        "column_count": len(header),
        "rows_scanned": rows_scanned,
        "row_count_is_complete": mode == "full",
        "malformed_rows_before_stop": malformed_rows,
        "ended_at_section_break": ended_at_section_break,
        "columns": [finalize_column(stats) for stats in column_stats],
    }
    if compute_hash:
        result["file_sha256"] = file_sha256(source.path)
    return result


def inspect_unstructured_text(
    source: Source, mode: str, sample_rows: int, compute_hash: bool, reason: str
) -> dict:
    lines_scanned = 0
    nonblank_lines = 0
    maximum_line_length = 0
    with open_text(source) as stream:
        for line in stream:
            lines_scanned += 1
            stripped = line.rstrip("\r\n")
            nonblank_lines += bool(stripped.strip())
            maximum_line_length = max(maximum_line_length, len(stripped))
            if mode == "schema" and lines_scanned >= sample_rows:
                break
    result = {
        "format": "unstructured_text",
        "source": source.display_name,
        "path": source.path.as_posix(),
        "archive_member": source.member,
        "file_size_bytes": source.path.stat().st_size,
        "compression": compression_name(source),
        "delimiter": None,
        "header_parsed_row": None,
        "schema_sha256": None,
        "column_count": 0,
        "rows_scanned": lines_scanned,
        "row_count_is_complete": mode == "full",
        "malformed_rows_before_stop": 0,
        "ended_at_section_break": False,
        "columns": [],
        "nonblank_lines": nonblank_lines,
        "maximum_line_length": maximum_line_length,
        "classification_reason": reason,
    }
    if compute_hash:
        result["file_sha256"] = file_sha256(source.path)
    return result


def write_markdown(path: Path, manifest: dict) -> None:
    lines = [
        "# Raw data inventory",
        "",
        f"- Generated: `{manifest['generated_at_utc']}`",
        f"- Inventory ID: `{manifest['inventory_id']}`",
        f"- Git commit: `{manifest['git_commit']}`",
        f"- Tracked worktree clean: `{manifest['git_tracked_worktree_clean']}`",
        f"- Mode: `{manifest['mode']}`",
        f"- Files/tables inspected: `{len(manifest['datasets'])}`",
        "",
        "This report contains structural metadata only and no input observations.",
        "",
    ]
    if manifest["discovery_errors"]:
        lines.extend(["## Discovery errors", ""])
        lines.extend(f"- {error}" for error in manifest["discovery_errors"])
        lines.append("")
    for dataset in manifest["datasets"]:
        lines.extend(
            [
                f"## `{dataset['source']}`",
                "",
                f"- Format: `{dataset['format']}`",
                f"- Compression: `{dataset['compression']}`",
                f"- Delimiter: `{dataset['delimiter']}`",
                f"- Size: `{dataset['file_size_bytes']}` bytes",
                f"- Header parsed row: `{dataset['header_parsed_row']}`",
                f"- Schema SHA-256: `{dataset['schema_sha256']}`",
                f"- Rows scanned: `{dataset['rows_scanned']}`",
                f"- Complete count: `{dataset['row_count_is_complete']}`",
                f"- Malformed rows before stop: `{dataset['malformed_rows_before_stop']}`",
                "",
                "| # | Column | Inferred type | Date format(s) | Date coverage | Missing tokens |",
                "| ---: | --- | --- | --- | --- | --- |",
            ]
        )
        for column in dataset["columns"]:
            coverage = ""
            if column["date_min"] or column["date_max"]:
                coverage = f"{column['date_min'] or ''} to {column['date_max'] or ''}"
            missing = ", ".join(
                f"`{token or '<blank>'}`: {count}"
                for token, count in sorted(column["missing_token_counts"].items())
            )
            name = column["name"] or "<blank>"
            lines.append(
                f"| {column['position']} | `{name}` | `{column['inferred_type']}` | "
                f"`{', '.join(column['date_formats'])}` | {coverage} | {missing} |"
            )
        lines.append("")
    if manifest["inspection_errors"]:
        lines.extend(["## Inspection errors", ""])
        lines.extend(f"- {error}" for error in manifest["inspection_errors"])
        lines.append("")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    args = parse_args()
    commit, tracked_clean = git_state()
    if args.require_clean and tracked_clean is not True:
        print(
            "Refusing inspection: tracked Git files are dirty or Git state is "
            "unavailable.",
            file=sys.stderr,
        )
        return 2
    sources, discovery_errors = discover_sources(args.roots)
    datasets = []
    inspection_errors = []
    for source in sources:
        try:
            datasets.append(inspect_source(source, args.mode, args.sample_rows, args.compute_hash))
        except ValueError as exc:
            source_name = (source.member or source.path.name).lower()
            if source_name.endswith(".txt"):
                try:
                    datasets.append(
                        inspect_unstructured_text(
                            source, args.mode, args.sample_rows, args.compute_hash, str(exc)
                        )
                    )
                except (OSError, UnicodeError, zipfile.BadZipFile) as text_exc:
                    inspection_errors.append(
                        f"{source.display_name}: {type(text_exc).__name__}: {text_exc}"
                    )
            else:
                inspection_errors.append(f"{source.display_name}: ValueError: {exc}")
        except (OSError, UnicodeError, csv.Error, zipfile.BadZipFile) as exc:
            inspection_errors.append(f"{source.display_name}: {type(exc).__name__}: {exc}")

    manifest = {
        "manifest_version": 1,
        "generated_at_utc": datetime.now(timezone.utc).isoformat(),
        "mode": args.mode,
        "sample_rows": args.sample_rows if args.mode == "schema" else None,
        "hashes_computed": args.compute_hash,
        "python_version": platform.python_version(),
        "platform": platform.platform(),
        "git_commit": commit,
        "git_tracked_worktree_clean": tracked_clean,
        "roots": [root.as_posix() for root in args.roots],
        "discovery_errors": discovery_errors,
        "inspection_errors": inspection_errors,
        "datasets": datasets,
        "privacy": {
            "contains_input_observations": False,
            "contains_sample_values": False,
            "allowed_content": "structural metadata only",
        },
    }
    identity_payload = {
        key: manifest[key]
        for key in (
            "manifest_version",
            "mode",
            "sample_rows",
            "hashes_computed",
            "git_commit",
            "git_tracked_worktree_clean",
            "roots",
            "discovery_errors",
            "inspection_errors",
            "datasets",
            "privacy",
        )
    }
    manifest["inventory_id"] = canonical_sha256(identity_payload)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    if args.markdown:
        write_markdown(args.markdown, manifest)

    if not sources:
        print("No supported data files found under the requested roots.", file=sys.stderr)
        return 2
    if discovery_errors or inspection_errors:
        print("Inspection completed with errors; review the manifest.", file=sys.stderr)
        return 1
    print(f"Inspected {len(datasets)} table(s); wrote {args.output}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
