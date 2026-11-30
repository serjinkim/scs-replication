# Data requirements

The pipeline searches recursively below the data root, so the teammate may
retain the downloaded folder structure. Exact filenames are declared in
`code/config/replication.json`; inventoried columns are recorded in
`data/data_inventory.md`.

## Required datasets

- CRSP CIZ daily security returns, monthly security data, daily indexes, and
  security-information history
- Compustat Fundamentals Annual and Quarterly
- CRSP/Compustat Merged link history
- WRDS monthly financial ratios
- FINRA short interest
- Ken French daily FF25, FF3, FF5, and momentum files
- Ken French monthly 49-industry returns and `Siccodes49.txt`

The code uses only the fields required by the paper constructions. Monthly and
annual Ken French tables that are not used in daily estimation are ignored.
Files beginning with `._` are macOS metadata and must not be used.

## FINRA standardized schema

The FINRA file must be named `scs_finra_short_interest.csv.gz` and contain:

| Column | Definition |
| --- | --- |
| `permno` | CRSP permanent security identifier |
| `short_date` | Date to which the reported short position applies |
| `available_date` | First date the observation was publicly available |
| `short_shares` | Shares sold short, in actual shares rather than thousands |

Optional `cusip8` and `ticker` columns may be retained for audit, but ticker is
never used as the primary link. Dates must be ISO `YYYY-MM-DD`. There must be
at most one row per `permno` and `available_date`. If the source is
twice-monthly, retain both releases; the pipeline selects the last observation
available before the monthly formation cutoff.

Synthetic example:

```csv
permno,short_date,available_date,short_shares,cusip8,ticker
10001,2017-12-15,2017-12-27,125000,36720410,AAA
10002,2017-12-15,2017-12-27,80000,59491810,BBB
```

The characteristic is `short_shares / CRSP formation shares outstanding`.
The Online Appendix confirms the ratio and monthly updating but not the
release-date convention; that convention remains an explicit assumption.

## Known missing prerequisites

The current inventory is not yet executable:

1. FINRA short interest is not present.
2. The WRDS ratio file lacks Appendix D.2 variable `be` (Book Equity). Supply
   the WRDS field; the pipeline deliberately does not invent a proxy.
3. The Ken French 49-industry return file is present, but `Siccodes49.txt` is
   not. It is needed to map CRSP SIC codes to the 49 industries.

Licensed raw files, firm observations, and generated managed returns must stay
outside the public Git repository. Package them for Canvas separately only if
their licenses permit course submission.
