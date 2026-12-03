# Shrinking the Cross-Section replication

Replication of Kozak, Nagel, and Santosh (JFE, 2020) for MIT 15.470. The
authors' release is kept unchanged in `scs-og-code/`; our code is in `code/`.

## Run

Needs MATLAB with the Statistics and Machine Learning Toolbox. From the
repository root:

```matlab
addpath('code')
results = runtests('code/tests');            % 7 quick tests
assert(numel(results) == 7 && all([results.Passed]))

run_scs_author()                             % author data only -> results/author

prepare_scs_inputs('path/to/downloads')      % raw data -> data/processed/managed_portfolios
run_scs_replication(fullfile('data','processed','managed_portfolios'))  % -> results/final
```

`run_scs_author` only uses `scs-og-code/Data`. It produces Figures 1-4 (with
the Pastor-Stambaugh curve in Figure 4), Table 1, the 50-anomaly row of
Table 4 (2005 split; the release has no script for Table 4),
`table_comparison.csv` / `table4_comparison.csv` against the printed tables,
and `data_comparison.csv` against the printed appendix means.

`prepare_scs_inputs` builds the FF25, 50-anomaly, 80-WFR and nonlinear
(1,375 and 3,400) portfolios in three versions: `paper` (to December 2017),
`combined` (to the latest common date) and `frozen_extended` (combined dates,
scaled with the paper sample). `coverage.csv` lists dates and counts.

`run_scs_replication` writes to `results/final`:

| Output | Content |
| --- | --- |
| `paper/` | Paper sample: Figures 1-8, Tables 1-4 |
| `combined/` | Paper start to latest date: Figures 1-8, Tables 1-3 |
| `new_only/` | January 2018 to latest date only: Figures 1-8, Tables 1-3 |
| `post2017_frozen/` | Fit through 2017, evaluated after: Table 4 alphas, `new_only_oos_r2.csv` |
| `data_comparison.csv` | Mean returns: printed vs author vs ours, and author-ours daily correlation |
| `table_comparison.csv` | Tables 1-3: printed vs author, paper, combined, new_only |
| `table4_comparison.csv` | Table 4: printed vs author, paper, post2017_frozen |
| `sample_comparison.csv` | Chosen L2 penalty and CV R-squared in each sample |
| `*/l2_check.csv` | L2 coefficients recomputed without the author code (paper formula and author covariance) |

Run `run_scs_author` first so its numbers show up in the comparisons. Fitted
models are cached in `models/` folders and reused while inputs, settings and
code are unchanged. In this main path a missing stock return for a held stock
stops the run; see "Adjusted samples" for what we did about that.

### Adjusted samples

On the full WRDS data the main path stops: on some days a stock held in a
portfolio has no CRSP daily return. Two versions handle this:

- `scs_build_adjusted_returns` + `run_adjusted_estimates`: drop every such
  day (results in `results/adjusted_samples/`).
- The scripts in `code/extra/` (`build_wfr5_returns`, `build_anomaly_*`):
  keep a day if, in every portfolio, the stocks without a return carry at
  most 5% of each leg's (drifted) weight; the leg return is then the return
  of the stocks we observe. **Our reported raw-data results use this 5%
  version.**

Both need the monthly signal panel that `prepare_scs_inputs` saves before
the step that stops. For the first:

```matlab
addpath('code')
cfg = scs_config();
load(fullfile('data','processed','scratch_work','monthly_signal_panel.mat'), 'panel')
scs_build_adjusted_returns(panel, fullfile('data','processed','scratch_work','daily_chunks'), ...
    scs_find_input('data/raw', cfg.file_names.crsp_daily_indexes), ...
    scs_find_input('data/raw', cfg.file_names.ff3_daily), ...
    fullfile('data','processed','adjusted_samples'), cfg)
run_adjusted_estimates()   % -> results/adjusted_samples/{anomaly, wfr_after_1970}
```

For the 5% version see `code/extra/README.md`.

`code/extra/` has the one-off side analyses (WFR with a 5% screen, anomaly
extensions, weight coverage, Overleaf table export); see its README.

## Running on the raw data

The data files are licensed (WRDS) or downloaded from Ken French's site and
are never committed.

**1. Software.** MATLAB R2023b or later (we used R2026b) with the Statistics
and Machine Learning Toolbox. 32 GB RAM and about 50 GB of free disk help
(raw files, cached daily data, models).

**2. Put the 14 input files in one folder.** `data/raw/` is convenient since
everything under `data/` except the two docs is git-ignored. Subfolders are
fine (the search is recursive), but each file name must appear only once.

```text
data/raw/
├── wrds/                                   # 9 WRDS files (names exactly as below)
│   ├── scs_ccm_link_history.csv.gz
│   ├── scs_compustat_funda_1950_latest.csv.gz
│   ├── scs_compustat_fundq_1960_latest.csv.gz
│   ├── scs_crsp_daily_1963_latest.csv.gz
│   ├── scs_crsp_daily_indices_1963_latest.csv.gz
│   ├── scs_crsp_monthly_1925_latest.csv.gz
│   ├── scs_crsp_security_info_history.csv.gz
│   ├── scs_wrds_finratios_monthly_1963_latest.csv.gz
│   └── scs_short_interest_combined_1973_2025.csv.gz
└── ken_french/                             # 5 Ken French CSVs, unedited
    ├── 25_Portfolios_5x5_Daily.csv
    ├── F-F_Research_Data_Factors_daily.csv
    ├── F-F_Research_Data_5_Factors_2x3_daily.csv
    ├── F-F_Momentum_Factor_daily.csv
    └── 49_Industry_Portfolios.csv
```

Other files (`scs_short_interest_1973_2024.csv.gz`, monthly Ken French
files, `Siccodes49.txt`, macOS `._*` files) are not needed. Expected columns
are in [`data/data_inventory.md`](data/data_inventory.md); a missing file or
column stops the run with its name. If MATLAB cannot read a `.csv.gz`, run
`gunzip -k` on it in place and the code will use the `.csv`.

**3. Run from the repository root, in this order.** The long steps are best
run in batch mode with a log, e.g.
`matlab -batch "addpath('code'); prepare_scs_inputs('data/raw')" > prepare.log 2>&1`.

```matlab
addpath('code')
results = runtests('code/tests');        % seconds; all 7 should pass
run_scs_author()                         % about 4 minutes -> results/author
prepare_scs_inputs('data/raw')           % longest step -> data/processed/
run_scs_replication(fullfile('data','processed','managed_portfolios'))  % -> results/final
```

Bad inputs stop the run with a message naming the file, column or date;
missing values are never filled in. Daily data and models are cached, so a
rerun after an error picks up where it stopped. Editing any `.m` file
invalidates the caches.

**4. Results** (`results/`, `coverage.csv`, `preparation_manifest.json`,
logs) are shared privately, not through Git.

## Paper specifications

| Input | Factors | Paper sample | CV folds |
| --- | ---: | --- | ---: |
| FF25 | 25 | July 1926 - December 2017 | 3 |
| Anomalies | 50 | November 1973 - December 2017 | 3 |
| WFR | 80 | September 1964 - December 2017 | 3 |
| Anomaly nonlinear terms | 1,375 | February 1974 - December 2017 | 2 |
| WFR nonlinear terms | 3,400 | September 1968 - December 2017 | 2 |

The post-2017 test fits everything through December 2017 and uses only later
data for evaluation. Market betas, volatility scaling, PC rotations,
penalties and coefficients are all fixed at the split.

## Source discrepancies and unresolved items

Author code and paper:

- The released `SCS_L1L2est.m` has the wrong function name on its first line
  and returns before the L1 results are available. We use a fixed copy in
  `code/author_compat/`; `scs-og-code/` is untouched.
- The released `regcov.m` replaces the sample covariance with
  `a*tr(S)/n*I + (1-a)*S`, `a = n/(n+T)`, in every estimate. The paper's
  estimator uses the sample covariance and mentions this Ledoit-Wolf type
  shrinkage only as an alternative in the appendix. The weight is about 0.4%
  for the 50 anomalies but about 20% for the 3,400 WFR interactions.
  `l2_check.csv` recomputes every L2 estimate both ways
  ([`scs_l2_check.m`](code/scs_l2_check.m)).
- The released main script does not produce all the figures and tables, does
  not build the WFR or nonlinear inputs, and has no Table 4 script.
- Appendix D's text on debt issuance disagrees with its displayed
  inequality; we follow the formula. The SUE text says EPS but the equation
  uses `IBQ`; we follow the equation.
- Appendix D implies a one-month information lag and a three-month lag for
  `BEQ`/`ATQ`. We apply both.
- The paper does not say which standard errors Table 4 uses for the
  intercepts. We report plain OLS standard errors, so the comparison with the
  printed t-stats is only approximate.
- The Pastor-Stambaugh comparison in Figure 4 is built from Appendix B. The
  single SMB/HML point in Figure 2 is not reproduced because neither the code
  nor the appendix says how it was calibrated.

Our data construction choices (the paper does not pin these down):

- Book equity follows Fama and French, which Appendix D item 2 cites for
  `value`: stockholders' equity (`SEQ`, else `CEQ+PSTK`, else `AT-LT`) plus
  `TXDITC` minus preferred stock (`PSTKRV`, else `PSTKL`, else `PSTK`);
  zero or negative values are set to missing. The same rule on quarterly
  items gives `BEQ` (`ff_book_equity` in
  [`scs_prepare_compustat.m`](code/scs_prepare_compustat.m)).
- WFR item 61 (`be`) is not in the WRDS ratio file we have. We use the
  annual FF book equity with the `value` timing; quarterly data can't be
  used because `rdq` starts after the WFR sample start (September 1964).
- Portfolios are scaled to the market's standard deviation the way the
  author file is: each portfolio over all its available days from July 1963
  to the sample end. The paper says "in-sample", but the author file
  matches every mean in Appendix Table 1, so we follow it. Within the paper
  sample the volatility ratios are between 0.76 and 1.03.
- If a firm has several quarterly reports that become usable on the same
  date, we use the latest fiscal quarter. Two reports for the same quarter on
  the same date stop the run.
- After a fiscal year-end change, Compustat can have two annual reports for
  one firm and fiscal year. We keep the one with the latest `datadate` that
  falls in that year. In quarterly data the same `fyearq`/`fqtr` can then
  appear twice; SUE is not computed for those quarters.
- Exact duplicate rows in CRSP daily, CRSP monthly and the WRDS ratios are
  collapsed into one. Duplicates with different values stop the run.
- The Ken French daily FF25 file has -99.99 (missing) for SMALL LoBM on
  1933-08-04. That day is dropped for all 25 portfolios.
- Short-interest release timing is not given in the paper. Our rules for a
  blank `available_date` and for duplicate rows are in
  [`data/README.md`](data/README.md).

Missing returns (what our raw-data results use, see "Adjusted samples"):

- On some days a stock held in a portfolio has no CRSP daily return
  (delisting, halts, missing data). The paper doesn't say how this was
  handled, and the author file has no gaps. We keep a day only if, in every
  portfolio of the set, stocks without a return carry at most 5% of each
  leg's weight, and compute the leg return from the observed stocks.
  Retained days through 2017: WFR80 87%, WFR3400 70%, anomaly 50 50%,
  anomaly 1375 34%.
- Early Compustat data often miss operating cash flow, so F-score is missing
  for many firms and the anomaly portfolios fail the 5% rule more often.
  Without F-score (49 signals) 83% of 1973-2017 days are kept. We report
  both, and a matched sample (July 1988 on) where both versions pass.
- The WFR samples start in January 1971, not September 1964 (80) /
  September 1968 (3,400). The WRDS ratios start in 1970, so the full WFR
  set can't be built for the earlier years.
- Portfolios are scaled as above, using only the dates kept (through
  December 2017 for the paper and frozen samples).

Running the code:

- `run_adjusted_estimates` and the scripts in `code/extra/` use paths
  relative to the repository (or the repository root as the working
  directory). The data and intermediate files sit on the teammate's machine
  and are not in the repository.

[`data/README.md`](data/README.md) describes the input files and
[`data/data_inventory.md`](data/data_inventory.md) the columns we received.
Licensed data and results are not in Git.
