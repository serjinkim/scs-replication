# Data contract

The input search is recursive, so the teammate may keep the download folder
structure. Exact filenames are fixed in `code/scs_config.m`.

## Required files

| Source | Filename |
| --- | --- |
| CCM link history | `scs_ccm_link_history.csv.gz` |
| Compustat annual | `scs_compustat_funda_1950_latest.csv.gz` |
| Compustat quarterly | `scs_compustat_fundq_1960_latest.csv.gz` |
| CRSP daily stocks | `scs_crsp_daily_1963_latest.csv.gz` |
| CRSP daily indexes | `scs_crsp_daily_indices_1963_latest.csv.gz` |
| CRSP monthly stocks | `scs_crsp_monthly_1925_latest.csv.gz` |
| CRSP security history | `scs_crsp_security_info_history.csv.gz` |
| WRDS monthly ratios | `scs_wrds_finratios_monthly_1963_latest.csv.gz` |
| Short interest (Compustat + FINRA) | `scs_short_interest_combined_1973_2025.csv.gz` |
| Ken French FF25 daily | `25_Portfolios_5x5_Daily.csv` |
| Ken French FF3 daily | `F-F_Research_Data_Factors_daily.csv` |
| Ken French FF5 daily | `F-F_Research_Data_5_Factors_2x3_daily.csv` |
| Ken French momentum daily | `F-F_Momentum_Factor_daily.csv` |
| Ken French 49 industries monthly | `49_Industry_Portfolios.csv` |

The exact received columns are recorded in `data_inventory.md`. Files beginning
with `._` are macOS metadata and are not inputs. Monthly/annual Ken French
files not listed above are unnecessary. The Ken French `Siccodes49.txt`
industry definitions are already stored in `code/ff49_sic_map.csv` and are
not a required download.

Book equity (`be`, `beq`, and WFR `be`) is constructed from the Compustat
components with the Fama-French definition; see the root README.

If MATLAB cannot read a `.csv.gz` file, decompress it next to the original
(`gunzip -k file.csv.gz`). The code uses `file.csv` when it exists.

## Short interest

File: `scs_short_interest_combined_1973_2025.csv.gz` (Compustat short-interest
history combined with FINRA releases, already mapped to PERMNO). Used columns:

| Column | Definition |
| --- | --- |
| `permno` | CRSP permanent security identifier |
| `short_date` | Date of the reported position |
| `available_date` | First date the observation was public (may be blank) |
| `short_shares` | Shares sold short, in actual shares |

`source`, `available_date_source`, `match_status`, and
`duplicate_permno_date` are kept for auditing and not used.

Confirmed by Appendix D item 30: `shortint` = shares shorted / shares
outstanding, updated monthly. Assumptions not confirmed by the sources
(`read_short_interest` in
[`scs_build_monthly_signal_panel.m`](../code/scs_build_monthly_signal_panel.m)):

1. Returns in month `t` use the latest observation with `available_date`
   no later than the end of month `t-1`.
2. A blank `available_date` is set to `short_date + 14` days (exchanges
   publish about eight business days after settlement).
3. Rows with the same PERMNO, `short_date`, and `available_date` are averaged;
   among rows with the same PERMNO and `available_date`, the latest
   `short_date` is kept.

Only cross-sectional ranks enter the portfolios, so the share units of
`short_shares` relative to CRSP `shrout` do not matter.

## Current blockers

None in the received inventory, given the book-equity and short-interest
assumptions above. Every column the code reads is present in
`data_inventory.md`. The author-data path (`run_scs_author`) has been run in
MATLAB R2026b; the raw-data path has not yet been run on the actual files.

Raw files, generated managed returns, and result files must remain outside the
public repository.
