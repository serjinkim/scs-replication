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

**Preconditions:** pull the exact commit named by the code author, work on a
dedicated executor branch, record `git rev-parse HEAD`, and make no code edits.

**Commands, in order:**

```sh
python3 code/python/inspect_raw_data.py \
  --roots data/raw data/external \
  --output data/manifests/raw_inventory.json \
  --markdown data/manifests/raw_inventory.md \
  --mode schema \
  --sample-rows 10000 \
  --require-clean
```

Copy the tracked template, fill every placeholder according to
`data/HANDOFF.md`, then validate it:

```sh
cp data/manifests/raw_download_metadata.template.json \
  data/manifests/raw_download_metadata.json

python3 code/python/validate_download_metadata.py \
  --metadata data/manifests/raw_download_metadata.json \
  --inventory data/manifests/raw_inventory.json \
  --output data/manifests/raw_download_metadata_validation.json
```

**Expected tracked outputs:**

```text
data/manifests/raw_inventory.json
data/manifests/raw_inventory.md
data/manifests/raw_download_metadata.json
data/manifests/raw_download_metadata_validation.json
```

After inspection, follow `data/HANDOFF.md` to copy and complete the provenance
template and run `validate_download_metadata.py`. The validation result must
have `pass: true`. Commit only the four expected files and return the executor
commit SHA; do not push directly to `main`.

**Do not:** run MATLAB preprocessing, edit downloaded files, add sample rows to
the report, or commit anything under `data/raw`, `data/external`,
`data/interim`, or `data/processed`.

**Stop and report immediately if:**

- the inspector reports a parsing error;
- a compressed archive is encrypted or corrupt;
- a file expected to be tabular contains no detectable header (plain-text
  definition files such as `Siccodes49.txt` are expected exceptions);
- a required folder is unexpectedly empty;
- any `FILL_*` placeholder remains in the download metadata;
- download metadata validation reports an unassigned or uninventoried file;
- a password, token, cookie, session identifier, or credential-bearing URL was
  accidentally entered (remove it locally and do not commit it);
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
Inventory ID:
Download metadata validation errors:
```

Do not patch the code on the execution computer. Return the report so the code
author can make a reviewed fix and issue a new commit.
