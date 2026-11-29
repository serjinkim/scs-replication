# Known author-code deviations and blockers

This register prevents silent fixes to the released implementation. Each item
must be resolved through a minimal, reviewable compatibility layer and a
regression test. The files under `scs-og-code/` remain frozen.

## KD-001 - L1/L2 entry-point name mismatch

- **Evidence:** `scs-og-code/SCS_L1L2est.m` declares its top-level function as
  `SCS_L2est`, although `scs_main.m` calls `SCS_L1L2est`.
- **Risk:** behavior can depend on MATLAB release and warning settings, and the
  intended L1/L2 routine is ambiguous to static tooling.
- **Resolution:** `code/python/build_author_compat.py` verifies the frozen
  source hash and generates a one-line name repair outside `scs-og-code/`.
  The same compatibility build also applies the separately recorded output
  instrumentation below.

## KD-002 - L1 results are not returned

- **Evidence:** `SCS_L1L2est.m` assigns `estimates = p` immediately after the
  L2 stage. It then computes the L1/L2 grid and adds `R2oos_L1L2` and bias
  fields to `p`, but never assigns the updated `p` to `estimates` before
  returning. The selected L1/L2 grid coordinates and coefficient objects are
  also not placed in the returned structure.
- **Risk:** `scs_main.m` cannot programmatically preserve the L1/L2 estimates
  needed for an auditable replication.
- **Resolution:** the compatibility build exposes already-computed grids,
  standard errors, cross-validation surfaces, selected indices, and fold
  coefficients, then returns the updated structure. It does not add or change
  estimator or cross-validation calls. Full-sample sparse coefficient-path
  construction is still missing from the release and remains a later
  replication task.

## KD-003 - L1/L2 always creates a figure

- **Evidence:** the L1/L2 contour routine is called unconditionally, even when
  all three `plot_*` options are false.
- **Risk:** headless execution can fail, and numerical validation is coupled to
  graphics availability.
- **Resolution:** the compatibility build guards only the contour plotting call
  with the routine's existing `plot_objective` flag. Numerical arrays and
  estimator calls are unchanged.

## KD-004 - released inputs do not cover all paper cases

- **Evidence:** the release includes model-ready FF25 and 50-anomaly files. It
  does not include WFR, anomaly-interaction, or WFR-interaction model-ready
  files. The released anomaly file has only the 50 base portfolio columns.
- **Risk:** running `scs_main.m` alone cannot reproduce the full paper and
  Internet Appendix.
- **Resolution:** reconstruct the missing inputs from the raw-data pipeline and
  keep them distinct from the frozen author-input benchmark.

## KD-005 - main script does not persist a reproducible result bundle

- **Evidence:** `scs_main.m` leaves `p` in the workspace and displays plots and
  tables, but does not write a versioned result with input hashes, environment,
  parameters, or run status.
- **Risk:** screenshots or copied console output are not an auditable benchmark.
- **Resolution:** the repository drivers write metadata and aggregate numerical
  results while calling the released estimator unchanged.

## KD-006 - main script cannot produce all released-input paper panels

- **Evidence:** the paper's FF25 section requires dual-penalty results in raw
  return and PC space, but the `ff25` branch of `scs_main.m` calls only
  `SCS_L2est`. The default anomaly branch calls L1/L2 only for raw returns
  unless `rotate_PC` is manually changed.
- **Risk:** a successful default run is not a reproduction of Figures 1-4.
- **Resolution:** `code/config/author_benchmarks.json` declares separate FF25
  and anomaly L1/L2 cases for raw returns and PCs. The instrumented driver runs
  one explicit case at a time and labels every result as patched author code.

## KD-007 - managed-portfolio scaling code is absent

- **Evidence:** Internet Appendix Tables 1-2 state that managed-portfolio
  returns are rescaled to the in-sample standard deviation of market excess
  returns. The released anomaly input has portfolio volatilities close to
  market volatility but materially nonzero market betas. Consistently,
  `scs_main.m` enables `demarket_unconditionally` and disables
  `devol_unconditionally` for managed inputs.
- **Risk:** independently scaling reconstructed inputs in the wrong order or
  over the wrong window changes the penalty problem. The withheld-sample
  scaling window cannot be inferred from the released construction code
  because that code is absent.
- **Resolution:** full-sample reconstruction scales raw managed returns once
  upstream and leaves market orthogonalization to the author estimator. The
  withheld scaling window remains an explicit acceptance item to resolve from
  returned benchmarks rather than an assumed convention.

## KD-008 - released L2 table formatter truncates the published table

- **Evidence:** Main Table 1 reports eleven rows in each panel, while both
  released copies of `table_L2coefs` hardcode `nrows = 10` and ignore the
  configurable `L2_table_rows` value used elsewhere in the release.
- **Risk:** copied console output cannot reproduce the published table even
  when the underlying coefficient and standard-error paths are correct.
- **Resolution:** the compatibility layer exposes the already-computed paths
  and selected standard errors. The Table 1 verifier selects and checks the
  published eleven rows from all 50 estimates without changing an estimator
  call or editing the author source.

## Acceptance rule

A compatibility patch is accepted only if its source hash, exact textual
changes, MATLAB release, and regression output are recorded. A patched result
must never be labeled an unmodified-author-code result.

The checked-in build manifest and unified diff are
`data/manifests/author_compat_patch.json` and
`data/manifests/author_compat.patch`. The generated MATLAB file is local and
ignored under `data/interim/author_compat/`.
