# MATLAB replication code

All economic transformations and estimators belong here unless they already
exist in `scs-og-code/`. New code should wrap the author implementation and
leave the reference tree unchanged.

## Prepared Gate 0 smoke check

After completing the raw-data inspection handoff, the executor can validate
MATLAB compatibility and the bundled author inputs from the repository root:

```sh
matlab -batch "addpath('code/matlab/drivers'); run_author_smoke"
```

This command does not estimate the paper models. It loads daily and monthly
FF25 and 50-anomaly inputs through the author loaders, validates dates and
dimensions, records the MATLAB environment, and writes:

```text
data/manifests/author_matlab_smoke.json
```

The script has been statically reviewed but cannot be executed on the code
author's computer because MATLAB is not installed there. The executor must
return the exact error report rather than patching it locally if it fails.

## Prepared frozen L2 benchmark

After the smoke check passes, run two consecutive copies of the included FF25
L2 benchmark with the predeclared tolerance:

```sh
matlab -batch "addpath('code/matlab/validation'); run_author_l2_repeatability('ff25_daily_l2')"
```

The command writes aggregate results under `results/author_benchmark/`. A
second case, `anomaly50_daily_l2`, freezes the L2 stage shared by the released
anomaly L1/L2 routine. It is a diagnostic, not a substitute for the paper's
L1/L2 result.

Configuration is in `code/config/author_benchmarks.json`; tolerances are frozen
in `code/config/tolerances.json`. Known blockers in the released L1/L2 entry
point are recorded in `docs/KNOWN_DEVIATIONS.md` and must not be fixed on the
execution computer.

## Prepared L1/L2 compatibility build

Before any L1/L2 run, generate the compatibility copy from the frozen source:

```sh
python3 code/python/build_author_compat.py
```

The builder refuses an unknown source hash, preserves the original CRLF line
endings, writes the execution copy only under ignored `data/interim/`, and
records an auditable manifest and unified diff under `data/manifests/`. The
compatibility result must be labeled as patched-author-code output.

The prepared single-case driver is:

```sh
matlab -batch "addpath('code/matlab/drivers'); run_author_l1l2_benchmark('ff25_daily_l1l2_raw')"
```

Available patched cases cover FF25 and 50 anomalies in both raw-return and PC
space. They correspond to the released inputs only; no WFR or interaction case
is declared because those model-ready inputs are absent from the release.

Run any patched case twice and compare every returned numeric field, nested CV
object, label, shape, source hash, and compatibility-patch hash with:

```sh
matlab -batch "addpath('code/matlab/validation'); run_author_l1l2_repeatability('anomaly50_daily_l1l2_raw')"
```

This can be substantially slower than the L2 repeatability gate because it
runs the complete sparse grid twice. The two runs must satisfy the frozen
repeatability tolerances; the driver never relaxes them after observing output.

## Prepared Internet Appendix Table 1 benchmark

The released daily 50-anomaly input is sufficient to check all 150 published
mean-return cells (50 portfolios in the full, pre-2005, and post-2005 samples):

```sh
matlab -batch "addpath('code/matlab/drivers'); run_appendix_table_01_benchmark"
```

The driver uses the author loader, checks the frozen 50-column order and sample
counts, annualizes daily means by 252, and writes the three registered target
artifacts under `results/appendix/table_01/`. A passing run must place every
unrounded estimate inside the paper's one-decimal rounding interval.

## Prepared partial Internet Appendix Table 3 benchmark

The release also contains two of the five model-ready inputs needed for the PC
variance table. Verify the FF25 and 50-anomaly panels with:

```sh
matlab -batch "addpath('code/matlab/drivers'); run_appendix_table_03_available_benchmark"
```

This uses the released `demarket.m` and `regcov.m`, plus the released FF25
unconditional volatility equalization. It writes an author-benchmark result,
not the final registered Appendix Table 3 artifacts: WFR and both interaction
panels remain missing, and the output explicitly sets `complete_target` to
false.

## MATLAB tests

From the repository root, run the synthetic MATLAB tests with:

```sh
matlab -batch "results = runtests('code/matlab/tests'); assertSuccess(results)"
```

These tests do not need WRDS data. They cover new MATLAB logic such as the
formation-date rank weights that are absent from the released author code.
