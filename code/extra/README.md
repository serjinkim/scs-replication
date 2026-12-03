# Side analyses

One-off scripts for the side analyses (WFR with a 5% missing-weight screen,
anomaly extensions, weight coverage, concentration, formation coverage,
Overleaf tables). They assume the repository root as working directory and
the teammate's local intermediate files (`work/`, `outputs/`,
`data/processed/scratch_work/`), which are not in the repo. Add `code/extra`
to the MATLAB path and call the functions from the prompt.

- `extract_observed.py`, `extract_wfr_observed.py`: CRSP daily returns to
  `work/coverage-observed/` and `work/wfr-observed/`. Run these first.
- `run_weight_coverage`, `run_no_fscore_coverage`, `run_concentration`,
  `diagnose_formation_coverage`, `diagnose_nonlinear_formation`: anomaly
  missing-weight coverage and undefined-portfolio causes (after
  `extract_observed.py`). Then `report_weight_audit.py`, then
  `report_formation_causes.py`.
- `run_wfr_weight_fast`, then `run_wfr_weight_raw` (after
  `extract_wfr_observed.py`): WFR missing-weight coverage.
  `run_wfr_weight_coverage` is the slower day-by-day version.
- WFR with the 5% screen: `build_wfr5_returns`, then `estimate_wfr5` (calls
  `write_wfr5_results` and `estimate_wfr80_priority`), then `finish_wfr80`.
- Anomaly extensions: `build_anomaly_match` then `estimate_anomaly_match`;
  `build_anomaly_extension(false)` and `(true)`, then
  `finish_anomaly_extension`, `estimate_anomaly_combined`,
  `audit_anomaly_frozen`; `build_anomaly_long(true)` then
  `estimate_anomaly_long`.
- `run_scs_available`, `build_partial_audit.py`: estimates and coverage for the
  managed portfolios in `data/processed/managed_portfolios/`.
- `diagnose_managed_returns`: finds held stocks with no return in a given
  formation month.
- `export_overleaf_tables.py`: LaTeX tables and figures for Overleaf. Run last.
