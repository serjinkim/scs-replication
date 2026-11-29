# Replication implementation plan

This project separates the authors' released estimation code from the new data
engineering required to reproduce the full paper and extend it beyond 2017.

## Use substantially as released

The following files contain the core numerical routines and should be retained
as the reference implementation. Changes should be limited to compatibility
fixes, tests, and explicit input/output handling.

- `cross_validate.m`: contiguous-fold cross-validation logic.
- `cvpartition_contiguous.m`: time-series fold construction.
- `elasticnet_sdf_HJdist.m`: dual-penalty objective and coefficient path.
- `l2est.m`: L2 estimator.
- `larsen.m`, `cholinsert.m`, `choldelete.m`: elastic-net path solver.
- `regcov.m`: regression covariance calculations.
- `parse_config.m`, `check_params.m`: parameter handling.
- `demarket.m`, `datenum2.m`: small transformation utilities.
- `anomnames.m`, `anomdescr.m`, `characteristics_names_map.m`: labels and
  characteristic descriptions, cross-checked against the Internet Appendix.

## Reuse after repair or refactoring

- `scs_main.m`: replace hard-coded paths and switches with a reproducible
  configuration, support every data provider, add deterministic output paths,
  and call the new data pipeline.
- `SCS_L2est.m`: preserve the estimator but return and export all results used
  in the paper and the withheld-sample tests.
- `SCS_L1L2est.m`: correct the top-level function name, verify PC-rotation
  propagation, and expose the full L1/L2 paths and selected model.
- `load_ff25.m` and `load_ff_anomalies.m`: support current Ken French archive
  layouts while preserving the frozen 2017 benchmark files.
- `load_managed_portfolios.m`: retain the expected managed-return schema but
  add strict schema, frequency, duplicate, coverage, and missingness checks.

## Build from scratch

1. Local configuration and input validation
   - Resolve a local `DATA_ROOT` without hard-coded user paths.
   - Validate files, columns, row counts, dates, uniqueness, and checksums.
   - Export non-confidential manifests for remote execution.

2. WRDS ingestion
   - Stream compressed CRSP CIZ daily and monthly files.
   - Standardize CRSP security history and daily index returns.
   - Load Compustat annual and quarterly fundamentals and apply research-format
     filters.
   - Apply date-valid CCM links.
   - Load WRDS Financial Ratios and FINRA short interest.

3. Stock-level characteristic panel
   - Implement the 50 anomaly definitions and reporting lags in Internet
     Appendix D.1.
   - Select the exact 68 WFR ratios in Appendix D.2 and add return lags 1-12.
   - Assign Fama-French 49 industries from historical SIC codes.
   - Preserve point-in-time dates and prevent look-ahead bias.

4. Managed portfolios
   - Apply cross-sectional ranks, divide ranks by `n + 1`, demean, and normalize
     by the sum of absolute deviations.
   - Replace missing characteristics with zero after normalization.
   - Exclude stocks below 0.01% of aggregate market capitalization.
   - Rebalance monthly and evolve weights as daily buy-and-hold positions.
   - Orthogonalize against the CRSP value-weighted market and rescale to market
     volatility.

5. Nonlinear characteristics
   - Build pairwise first-order interactions plus squares and cubes.
   - Renormalize the products without reranking.
   - Produce 1,375 anomaly and 3,400 WFR managed portfolios.

6. Paper outputs
   - Reproduce the FF25 and 50-anomaly benchmark results from the released data.
   - Add WFR and interaction figures and tables.
   - Implement the pre-2005 estimation and 2005-2017 withheld-sample tests in
     Table 4, including CAPM, FF6, characteristic-sparse, and PC-sparse
     benchmarks.
   - Export deterministic tables, figures, diagnostics, and run logs.

7. Updated analysis
   - Keep the authors' 2017 files frozen as the exact replication benchmark.
   - Treat current CRSP CIZ and Ken French files as a separate data vintage.
   - Extend the analysis through the latest mutually available month and report
     the FIZ/CIZ break explicitly.

## Expected model-ready files

The new pipeline will create private, rebuildable inputs under
`data/processed/managed_portfolios/`, including:

```text
managed_portfolios_anom_d_50_updated.csv
managed_portfolios_wfr_d_80.csv
managed_portfolios_anom_interactions_d_1375.csv
managed_portfolios_wfr_interactions_d_3400.csv
```

These data products are not committed to Git. Only aggregate tables, figures,
and non-confidential validation metadata may be published.
