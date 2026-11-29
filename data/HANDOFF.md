# Data handoff

This file is the standing contract between the code author and the data
executor. Update the **Current assignment** section on every handoff.

## Roles

- **Data executor:** stores licensed/raw data, runs the exact inspection and
  preprocessing commands issued through Git, and returns metadata, logs, and
  aggregate outputs. The executor does not author or patch preprocessing code.
- **Code author:** writes the pipeline from contracts and synthetic fixtures,
  reviews returned diagnostics, fixes the code in the repository, and issues
  the next exact command.

Git is not a data-transfer mechanism. Never commit WRDS observations,
firm-level samples, processed firm panels, credentials, query URLs containing
tokens, or screenshots containing protected rows.

## Local-only file layout

Place original downloads without renaming their internal columns:

```text
data/
├── external/ken_french/
│   ├── Siccodes49.zip
│   ├── F-F_Research_Data_Factors*.zip
│   ├── F-F_Research_Data_5_Factors_2x3*.zip
│   ├── F-F_Momentum_Factor*.zip
│   └── 25_Portfolios_5x5*.zip
└── raw/wrds/
    ├── ccm/
    ├── compustat/annual/
    ├── compustat/quarterly/
    ├── crsp/daily/
    ├── crsp/monthly/
    ├── crsp/indexes/
    ├── crsp/security_info/
    ├── financial_ratios/
    └── short_interest/
```

Keep compressed originals. Do not modify, merge, or overwrite a download.

## What may be committed

Only metadata with no row-level observations may be added under
`data/manifests/`, including:

- filenames, byte sizes, compression, and checksums;
- exact column names and inferred types;
- row counts, date coverage, duplicate counts, and missing-value counts;
- WRDS query settings and data vintage;
- pass/fail validation summaries.

Do not commit first rows or representative observations, even for debugging.
If a row-specific failure must be diagnosed, report only a salted record hash,
the failing column, error class, and non-sensitive structural information.

## Current assignment - Phase 0 inspection

1. Pull the commit named by the code author.
2. Confirm all expected downloads are in the folders above.
3. From the repository root, run:

```sh
python3 code/python/inspect_raw_data.py \
  --roots data/raw data/external \
  --output data/manifests/raw_inventory.json \
  --markdown data/manifests/raw_inventory.md \
  --mode schema \
  --sample-rows 10000
```

4. Review both manifest files to confirm that they contain metadata only.
5. Commit the two manifests and update the completion block below.
6. Do not run preprocessing until `code/HANDOFF.md` assigns it.

For an accepted schema manifest, the code author may later request a full
count/hash pass:

```sh
python3 code/python/inspect_raw_data.py \
  --roots data/raw data/external \
  --output data/manifests/raw_inventory_full.json \
  --markdown data/manifests/raw_inventory_full.md \
  --mode full \
  --hash
```

The full pass can be slow because it streams every compressed row.

## Code-author review after the handoff

This is not an additional executor command in the current assignment. After
the schema manifests are committed, the code author runs:

```sh
python3 code/python/validate_raw_contracts.py \
  --manifest data/manifests/raw_inventory.json \
  --output data/manifests/raw_contract_validation.json \
  --markdown data/manifests/raw_contract_validation.md
```

Compustat and CCM columns already requested are checked immediately. CRSP CIZ,
Financial Ratios, short-interest, and Ken French contracts remain provisional
until the returned headers are reviewed; a provisional structural pass is not
permission to start ingestion.

## Executor completion block

Fill this in when returning work:

```text
Git commit executed:
Operating system:
Python version:
MATLAB version and toolboxes:
Manifest files committed:
Command exit code:
Files with inspection errors:
Files missing from the expected layout:
Notes:
```
