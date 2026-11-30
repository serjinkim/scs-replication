# Shrinking the Cross-Section replication

Replication of Kozak, Nagel, and Santosh (JFE, 2020) for MIT 15.470. The
original release is preserved unchanged in `scs-og-code/`; all adaptation is
in `code/`.

## Run

MATLAB with the Statistics and Machine Learning Toolbox. From the repository
root:

```matlab
addpath('code')
results = runtests('code/tests');            % 7 quick checks
assert(numel(results) == 7 && all([results.Passed]))

run_scs_author()                             % author data only -> results/author

prepare_scs_inputs('path/to/downloads')      % raw data -> data/processed/managed_portfolios
run_scs_replication(fullfile('data','processed','managed_portfolios'))  % -> results/final
```

`run_scs_author` uses only `scs-og-code/Data`: Figures 1--4 (with the
Pastor--Stambaugh curve in Figure 4), Table 1, the 50-anomaly row of Table 4
(the paper's 2005 split, which the release has no driver for),
`table_comparison.csv`/`table4_comparison.csv` against the printed tables, and
`data_comparison.csv` against the printed appendix means.

`prepare_scs_inputs` builds the FF25, 50-anomaly, 80-WFR, and nonlinear
(1,375 and 3,400) portfolios in three versions: `paper` (to December 2017),
`combined` (to the latest common date), and `frozen_extended` (combined dates,
scale fixed at the paper sample). `coverage.csv` lists dates and counts.

`run_scs_replication` writes to `results/final`:

| Output | Content |
| --- | --- |
| `paper/` | Paper sample: Figures 1--8, Tables 1--4 |
| `combined/` | Paper start to latest date: Figures 1--8, Tables 1--3 |
| `new_only/` | January 2018 to latest date only: Figures 1--8, Tables 1--3 |
| `post2017_frozen/` | Fitted through 2017, evaluated after: Table 4 alphas, `new_only_oos_r2.csv` |
| `data_comparison.csv` | Mean returns, printed vs author vs ours, and author-ours daily correlation |
| `table_comparison.csv` | Tables 1--3: printed vs author, paper, combined, new_only |
| `table4_comparison.csv` | Table 4: printed vs author, paper, post2017_frozen |
| `sample_comparison.csv` | Selected L2 shrinkage and CV R-squared in each sample |
| `*/l2_check.csv` | L2 coefficients recomputed without author code: paper formula vs author covariance |

Run `run_scs_author` first so its tables appear in the comparisons. Model
results are cached and reused only while inputs, settings, and code are
unchanged. A missing portfolio return stops the run; it is never set to zero.

## Teammate handoff: running on the raw data

Everything needed is in this repository except the data files, which are
licensed (WRDS) or downloaded separately (Ken French) and are never committed.

**1. Software.** MATLAB R2023b or later (tested on R2026b) with the
Statistics and Machine Learning Toolbox. Recommended: 32 GB RAM and about
50 GB free disk (raw files, cached daily data, and models).

**2. Put the 14 input files in one folder.** `data/raw/` inside the
repository is convenient: everything under `data/` except the two README/
inventory files is git-ignored. Subfolders are fine because the search is
recursive, but each file name must appear exactly once.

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

Other files (`scs_short_interest_1973_2024.csv.gz`, monthly Ken French files,
`Siccodes49.txt`, macOS `._*` files) are not needed. Expected columns are in
[`data/data_inventory.md`](data/data_inventory.md); a missing file or
column stops the run with its name. If MATLAB cannot read a `.csv.gz`, run `gunzip -k` on it in
place; the code then uses the `.csv`.

**3. Run, from the repository root, in this order.** Long steps are best run
in batch mode with a log, e.g.
`matlab -batch "addpath('code'); prepare_scs_inputs('data/raw')" > prepare.log 2>&1`.

```matlab
addpath('code')
results = runtests('code/tests');        % seconds; 7 must pass
run_scs_author()                         % about 4 minutes -> results/author
prepare_scs_inputs('data/raw')           % longest step -> data/processed/
run_scs_replication(fullfile('data','processed','managed_portfolios'))  % -> results/final
```

`prepare_scs_inputs` stops with an `SCS:` error identifier and a message
naming the file, column, or date when an input does not meet the contract;
it never fills a missing value silently. Daily-data and model results are
cached, so a rerun after an error resumes, except that editing any `.m` file
invalidates the caches.

**4. Send back** (privately, not through Git): the `results/` folder,
`data/processed/managed_portfolios/coverage.csv` and
`preparation_manifest.json`, and any log or error message. Do not commit
`data/` or `results/`.

## Fixed paper specifications

| Input | Factors | Paper sample | CV folds |
| --- | ---: | --- | ---: |
| FF25 | 25 | July 1926--December 2017 | 3 |
| Anomalies | 50 | November 1973--December 2017 | 3 |
| WFR | 80 | September 1964--December 2017 | 3 |
| Anomaly nonlinear terms | 1,375 | February 1974--December 2017 | 2 |
| WFR nonlinear terms | 3,400 | September 1968--December 2017 | 2 |

The post-2017 test fits through December 2017 and uses only later observations
for evaluation. Market betas, volatility scales, PC rotations, penalties, and
coefficients are frozen at the split.

## Source discrepancies and unresolved items

- The released `SCS_L1L2est.m` declares the wrong entry-point name and returns
  before its L1 results are exposed. `code/author_compat/SCS_L1L2est.m` is a
  fixed, documented compatibility copy; `scs-og-code/` is not edited.
- The released `regcov.m` replaces the sample covariance with
  `a*tr(S)/n*I + (1-a)*S`, `a = n/(n+T)`, in every estimate. The paper's
  estimator uses the sample covariance; the appendix discusses this
  Ledoit--Wolf shrinkage only as an alternative. The weight is about 0.4% for
  the 50 anomalies but about 20% for the 3,400 WFR interactions. `l2_check.csv`
  recomputes every L2 estimate independently both ways
  ([`scs_l2_check.m`](code/scs_l2_check.m)).
- The released main script does not produce all dual-penalty figures/tables,
  does not construct WFR/nonlinear inputs, and has no complete Table 4 driver.
- Appendix D's debt-issuance prose conflicts with its displayed inequality;
  the displayed formula is preserved. Its SUE prose refers to EPS while the
  equation uses `IBQ`; the equation is preserved.
- Appendix D supports a one-month information lag and explicit three-month
  lags for `BEQ`/`ATQ`. Both restrictions are enforced.
- Book equity follows Fama and French, as Appendix D item 2 cites for
  `value`: stockholders' equity (`SEQ`, else `CEQ+PSTK`, else `AT-LT`) plus
  `TXDITC` minus preferred stock (`PSTKRV`, else `PSTKL`, else `PSTK`);
  nonpositive values are missing. The same rule with quarterly items gives
  `BEQ` (`ff_book_equity` in [`scs_prepare_compustat.m`](code/scs_prepare_compustat.m)). This is an
  assumption: the appendix cites FF but does not restate the formula.
- WFR item 61 (`be`, total book equity) is absent from the WRDS ratio file
  received. It is the annual FF book equity with the `value` timing; quarterly
  data cannot be used because `rdq` coverage starts after the WFR sample's
  September 1964 start.
- The Figure 4 Pastor--Stambaugh proportional-shrinkage comparison is
  implemented from Appendix B. The isolated SMB/HML comparison point in
  Figure 2 is not reconstructed because its calibration is not identified by
  the released code or appendix.
- Managed portfolios are rescaled to the market's standard deviation as in
  the released author file: each portfolio over all its available days from
  July 1963 through the sample end, not only the paper sample. The paper says
  "in-sample", but the author file reproduces every printed mean in Appendix
  Table 1 within rounding, so its convention is followed. Within the paper
  sample the resulting volatility ratios range from 0.76 to 1.03.
- When a firm releases several quarterly reports that become usable on the
  same date, the latest fiscal quarter is used ("latest quarterly report").
  Two reports for the same fiscal quarter at the same date stop the run.
- The paper does not identify Table 4's intercept standard-error estimator.
  The output uses conventional OLS standard errors and treats published-value
  comparison as diagnostic, not a validation pass/fail gate.
- Short-interest release timing is not specified by the paper. The rules
  for missing `available_date` values and duplicate rows are assumptions
  documented in [`data/README.md`](data/README.md).

Current external-data blockers and exact schemas are in
[`data/README.md`](data/README.md); the received inventory is retained in
[`data/data_inventory.md`](data/data_inventory.md). Licensed data and generated
results are excluded from Git.
