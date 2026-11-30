# Execution guide

## Requirements

- MATLAB with Statistics and Machine Learning Toolbox and Parallel Computing
  Toolbox. The author L1/L2 routine uses `parfor`.
- Python 3, used only to build the audited compatibility copy of
  `SCS_L1L2est.m`.
- The files and missing prerequisites listed in
  [`DATA_REQUIREMENTS.md`](DATA_REQUIREMENTS.md).

Run from the repository root. Raw files may remain compressed.

## 1. Prepare scratch inputs

```matlab
addpath('code/matlab');
prepare_scs_inputs('E:\AP_Project\downloads', ...
    fullfile('data','processed','managed_portfolios'));
```

This performs one streamed pass over CRSP daily data, builds the monthly
signals, and writes three author-compatible variants for each portfolio set:

- `paper`: original sample ending December 2017;
- `frozen_extended`: paper-sample volatility scaling applied unchanged to the
  later data;
- `combined`: scaling recomputed over the complete extended sample.

The preparation step stops instead of substituting data if FINRA, `be`, or the
FF49 SIC map is absent. Temporary daily partitions are placed under ignored
`data/processed/scratch_work/`. A completed daily scan is reused when the three
daily source files have the same paths, sizes, and modification times.

## 2. Run the replication

```matlab
addpath('code/matlab');
run_scs_replication(fullfile('data','processed','managed_portfolios'), ...
    fullfile('results','final'));
```

Expected result groups:

```text
results/final/
├── author_audit/          supplied author data and patched author estimator
├── scratch_paper/         same-sample Figures 1-8 and Tables 1-4
├── combined/              results re-estimated through the latest common date
├── extension_oos/         parameters frozen at 2017, evaluated on 2018-latest
├── input_audit/           rebuilt vs released 50-anomaly return diagnostics
├── comparison_summary.csv
└── run_manifest.json
```

The nonlinear runs are expensive. Do not edit code on the execution machine
after a failure. Completed model `.mat` files are reused on restart. Return the
MATLAB identifier, stack trace, Git commit, and the preparation/run manifest
to the code author.

## Completion check

The run is complete only when both manifests exist, all eight paper figures
and four paper tables exist under `scratch_paper`, and the post-2017 frozen-OOS
table contains all three candidate sets.
