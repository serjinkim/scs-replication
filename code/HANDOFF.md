# Code execution handoff

This is the only authoritative run instruction for the data executor. It must
name one bounded task, its input manifest, exact command, expected artifacts,
and stop conditions. The code author updates it before every remote run.

The executor runs preprocessing but does not write or hot-fix the
preprocessing implementation. All code changes are made by the code author,
reviewed in Git, and then pulled onto the execution computer.

## Technology policy

- Preserve `scs-og-code/` as the author reference implementation.
- Use MATLAB for ingestion after format standardization, signal construction,
  managed portfolios, estimation, tables, and figures.
- Use Python only for metadata-only streaming inspection and other explicitly
  documented infrastructure missing from the author code.
- Never implement the same economic calculation independently in MATLAB and
  Python and choose whichever result looks closer to the paper.

## Current assignment - inspect raw files only

**Inputs:** local files under `data/raw/` and `data/external/`.

**Command:**

```sh
python3 code/python/inspect_raw_data.py \
  --roots data/raw data/external \
  --output data/manifests/raw_inventory.json \
  --markdown data/manifests/raw_inventory.md \
  --mode schema \
  --sample-rows 10000
```

**Expected tracked outputs:**

```text
data/manifests/raw_inventory.json
data/manifests/raw_inventory.md
```

**Do not:** run MATLAB preprocessing, edit downloaded files, add sample rows to
the report, or commit anything under `data/raw`, `data/external`,
`data/interim`, or `data/processed`.

**Stop and report immediately if:**

- the inspector reports a parsing error;
- a compressed archive is encrypted or corrupt;
- a file expected to be tabular contains no detectable header (plain-text
  definition files such as `Siccodes49.txt` are expected exceptions);
- a required folder is unexpectedly empty;
- Git shows a raw or processed data file staged for commit.

## Failure report template

```text
Git commit executed:
Exact command:
Exit code:
Last 50 log lines:
Manifest entry or stage that failed:
Expected behavior:
Observed behavior:
Whether any raw file was modified (must be no):
```

Do not patch the code on the execution computer. Return the report so the code
author can make a reviewed fix and issue a new commit.
