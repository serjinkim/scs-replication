# Replication implementation plan

## Objective and non-negotiable rules

The project must reproduce the empirical results in the paper and Internet
Appendix while respecting four constraints:

1. The data executor keeps all licensed and large raw data on the execution
   computer. Raw observations never enter Git.
2. The code author develops from schemas, metadata, logs, and synthetic
   fixtures and does not need a local copy of WRDS data.
3. The authors' released MATLAB code under `scs-og-code/` is the numerical
   reference. It is wrapped and tested rather than silently rewritten.
4. MATLAB is the default for economic transformations, portfolio construction,
   estimation, and output generation. Python is limited to infrastructure that
   is absent from the released code, such as streaming compressed-file
   inspection and manifest creation. Every exception must be documented.

The source-of-truth order is:

1. paper and Internet Appendix for definitions, timing, samples, and reported
   outputs;
2. authors' code for numerical implementation details;
3. frozen authors' input files for a historical benchmark;
4. current WRDS and Ken French files for reconstruction or extension.

Conflicts are never resolved silently. They are recorded with the chosen rule,
reason, and effect on results before implementation.

## Two separate replication tracks

### Track A - frozen historical benchmark

Run the authors' data and MATLAB routines as close to released form as
possible. This establishes numerical reference outputs independent of the new
WRDS pipeline.

- FF25: daily, July 1926-December 2017.
- 50 anomalies: daily, November 1973-December 2017.
- WFR: daily, September 1964-December 2017.
- Anomaly interactions: daily, February 1974-December 2017.
- WFR interactions: daily, September 1968-December 2017.
- Withheld test: estimate through December 2004 and test 2005-2017.

The released repository currently contains FF25 and 50-anomaly inputs, but not
the WFR or interaction inputs. Track A therefore has two layers: reproduce the
included cases first, then reconstruct the missing model-ready inputs.

### Track B - raw-data reconstruction and extension

Build the stock-level inputs from WRDS and public Ken French definitions. Keep
this track separate because current CRSP CIZ data and revised Ken French files
are a different data vintage. A modern-data result is not evidence that the
2017 historical replication succeeded.

## Collaboration protocol

The Git commit is the unit of handoff.

1. Code author pushes code, config, synthetic tests, and updated instructions.
2. Executor pulls the named commit and records that commit SHA in the run log.
3. Executor runs only the command listed in `code/HANDOFF.md`.
4. Executor works on a dedicated handoff branch and commits metadata-only
   manifests, validation summaries, aggregate results, and logs. No raw or
   firm-level observations are committed. The code author reviews or
   cherry-picks the returned commit; the executor does not push directly to
   `main`.
5. Code author reviews those artifacts, writes or fixes the next stage, and
   updates both handoff files.

The split is author-versus-executor, not code-versus-preprocessing: the code
author writes all preprocessing logic, while the executor runs it against the
data that remain on the execution computer. The executor never makes an
unreviewed local fix; failures return to the code author through the handoff.

Every run must identify:

- Git commit SHA;
- MATLAB, Python, and operating-system versions;
- input manifest ID and file hashes when available;
- configuration file;
- start/end timestamps and exit status;
- row counts and validation results at each pipeline boundary.

The operational instructions live in:

- `data/HANDOFF.md`: what files the executor must place and what metadata may
  be returned;
- `code/HANDOFF.md`: the exact command to run and the artifacts to hand back.

Known defects or missing outputs in the release are tracked in
`docs/KNOWN_DEVIATIONS.md`. They are not silently normalized into the new code.

### Remote execution matrix

Only one row is active in `code/HANDOFF.md` at a time. Stages 0A and 0B are
independent, but Stage 1 and later cannot start until their preceding evidence
has been reviewed and committed.

| Stage | Code author produces | Data executor runs/returns | Acceptance evidence |
| --- | --- | --- | --- |
| 0A Raw inspection | Metadata-only inspector, provenance template | Inspector and provenance validator on local downloads | Inventory ID, header fingerprints, exact download metadata, no row values |
| 0B Author baseline | Frozen checksums, MATLAB wrappers, tolerances | Bundled author-data smoke and repeatability runs | Input hashes, environment, identical repeated numerical outputs |
| 1 Contracts | Reviewed source contracts | Contract validator only | Exact columns/files/filters/vintage; every source marked strict |
| 2 Standard panel | MATLAB chunked ingestion and synthetic tests | Ingestion on licensed files | Key uniqueness, link/date coverage, missingness and no-look-ahead diagnostics |
| 3 Characteristics | MATLAB formulas from Appendix D and boundary fixtures | Signal construction | Ordered 50 anomaly and 80 WFR coverage/identity checks |
| 4 Portfolios | MATLAB rank, holdings, scaling and reconciliation code | Daily portfolio construction | Appendix Tables 1-2 and weight/holdings invariants |
| 5 Interactions | MATLAB nonlinear expansion and count tests | 1,375/3,400 portfolio construction | Exact names/counts/order and Appendix Table 3 |
| 6 Estimation | Thin wrappers around released estimators | Frozen cases, then rebuilt-data cases | Main Figures 1-8, Tables 1-3, Appendix Figures 1-5 |
| 7 Withheld test | Pre-2005 freeze and regression driver | Strict 2005-2017 evaluation | Main Table 4 with proof that test data never enter fitting |

At each row, the executor returns only the artifacts named in the current
handoff. A failure report is itself a valid handoff result; a local hot-fix is
not.

## Repository architecture

```text
code/
├── HANDOFF.md
├── config/                         Committed data contracts and run configs
├── matlab/
│   ├── drivers/                    Thin reproducible entry points
│   ├── ingestion/                  Raw-to-standardized tables
│   ├── characteristics/            Appendix D definitions and timing
│   ├── portfolios/                 Weights and daily buy-and-hold returns
│   ├── estimation/                 Wrappers around scs-og-code
│   └── validation/                 Gates and paper-output comparisons
└── python/
    └── inspect_raw_data.py         Metadata-only streaming inspection

data/
├── HANDOFF.md
├── external/                       Local public downloads; ignored
├── raw/                            Local licensed downloads; ignored
├── interim/                        Rebuildable firm-level data; ignored
├── processed/                      Model-ready returns; ignored
└── manifests/                      Commit-safe metadata only

scs-og-code/                        Frozen author reference implementation
tests/fixtures/                     Small synthetic, non-proprietary fixtures
results/                            Aggregate reproducible paper outputs
```

Do not edit an author routine merely to make the new pipeline convenient.
Prefer a wrapper under `code/matlab/`. If an author file must be repaired, keep
the change minimal, add a regression test, and document the deviation.

## Pipeline and acceptance gates

### Gate 0 - freeze the author benchmark

1. Inventory `scs-og-code/` and record checksums of the released files.
2. Repair only blocking compatibility issues, including the top-level function
   name mismatch in `SCS_L1L2est.m`, through a documented patch or wrapper.
3. Run FF25 and the released 50-anomaly daily and monthly inputs.
4. Save deterministic numerical outputs before altering the input loaders.

Pass condition: fixed inputs and configuration reproduce identical dates,
asset labels, selected penalties, coefficient paths, and tables across two
consecutive runs, subject only to a predeclared floating-point tolerance.

The first paper-output benchmark is Main Table 1. Run the raw and PC anomaly
cases in MATLAB from the repository root:

```matlab
addpath('code/matlab/drivers');
run_author_l1l2_benchmark('anomaly50_daily_l1l2_raw', pwd);
run_author_l1l2_benchmark('anomaly50_daily_l1l2_pc', pwd);
```

Then compare the two aggregate reports with the paper's published values:

```sh
python3 code/python/verify_main_table_01.py
```

This writes the three artifacts registered for `main_table_01`. PC coefficient
signs are compared in absolute value because SVD eigenvector signs are
arbitrary; raw-portfolio coefficient signs and all absolute t-statistics are
checked against the paper's two-decimal rounding intervals.

### Gate 1 - inspect and contract the raw data

The executor runs `code/python/inspect_raw_data.py` directly on compressed
files. The script must never copy observations into its output. It reports file
paths, compression, exact headers, inferred types, date formats and coverage,
missing-value codes, row/malformed-row counts, a stable inventory ID, per-table
header fingerprints, the exact Git commit/clean-state, and optional file
hashes. Issued handoffs use `--require-clean`, so an executor cannot
accidentally inspect data with an unreviewed local code patch.

File contents cannot reveal the WRDS library/table name, chosen query filters,
or download vintage reliably. The executor therefore also fills
`data/manifests/raw_download_metadata.json` from the tracked template.
`code/python/validate_download_metadata.py` rejects placeholders and possible
secrets, requires every contract source, and reconciles every declared local
file to the inventory before the metadata can be accepted.

After inspection, create a versioned contract for each source containing:

- exact path/glob and source vintage;
- required and optional columns;
- key and duplicate policy;
- date columns and valid ranges;
- units and scaling;
- WRDS download filters;
- allowed missing values and sentinel codes;
- expected relation to other files.

The initial machine-readable contracts are in `code/config/raw_contracts.json`.
`code/python/validate_raw_contracts.py` matches them against the committed
metadata-only inventory. A source marked `awaiting_manifest` or
`provisional_until_manifest` is not ingestion-ready even when its current
structural checks pass.

Pass condition: every required source has exactly one accepted file or an
explicit partition set, all required columns exist, and the manifest contains
no row-level licensed data. Download provenance validation must also pass, with
every inventoried file assigned to exactly one declared source.

### Gate 2 - standardized security/fundamental panel

Implement MATLAB ingestion in bounded chunks so the executor does not need to
hold all raw and intermediate tables in memory at once.

- CRSP daily and monthly securities, security history, and daily market index.
- Compustat annual and quarterly fundamentals with research-format filters.
- CCM link history using date-valid `LC`, `LU`, or `LS` links and primary flags
  `P` or `C`.
- WRDS Financial Ratios and FINRA short interest.
- Fama-French 49-industry SIC definitions.

Pass condition: security-date and company-report keys are unique under the
declared policy; link coverage, unmatched counts, duplicates, and date coverage
are reported; no look-ahead join is possible.

### Gate 3 - Appendix D characteristic engine

Implement the 50 anomaly characteristics exactly as defined in Appendix D.1.
Annual signals use the paper's July-June timing convention. Monthly signals use
the latest quarterly report lagged at least one month plus any additional
signal-specific lag. Implement the 68 retained WFR ratios from Appendix D.2 and
add monthly returns `t-1` through `t-12` to obtain 80 WFR characteristics.

The ordered, machine-readable specifications are
`code/config/characteristics/anomalies.json` and
`code/config/characteristics/wfr.json`. The anomaly specification is tested
against the exact 50-column order in the frozen author input. Shared derived
items such as book equity remain named dependencies until their own formula and
missing-value policy are frozen; implementations may not silently substitute a
conventional definition.

Industry signals use date-appropriate CRSP/Compustat SIC values mapped through
the Fama-French 49-industry definitions. Missing signals remain missing until
the portfolio-normalization step.

Pass condition: each characteristic has a machine-readable formula/timing
specification, coverage diagnostics, and hand-checked synthetic boundary cases.

### Gate 4 - managed portfolio construction

At each monthly formation date:

1. exclude stocks below 0.01% of aggregate market capitalization;
2. rank nonmissing values cross-sectionally with average ranks for ties;
3. divide ranks by `n + 1`;
4. demean and divide by the sum of absolute deviations;
5. replace remaining missing portfolio weights by zero;
6. rebalance monthly and evolve holdings as a daily buy-and-hold strategy;
7. rescale each raw characteristic-managed portfolio return to the in-sample
   standard deviation of market excess returns;
8. pass those scaled, not-yet-orthogonalized returns to the author estimator,
   which removes their CRSP value-weighted market exposure using full-sample
   betas for the main results.

This ordering is supported by the released managed inputs: their volatilities
are approximately equal to market volatility while their market betas are not
zero, and `scs_main.m` therefore enables de-marketing but disables its own
de-vol step. FF25 is different: its estimator performs both transformations
because the downloaded FF25 input is not pre-scaled. In the withheld test,
market betas are estimated only through 2004, and the final OOS MVE return is
scaled to OOS market volatility. The candidate-portfolio volatility-scaling
window for the withheld case remains unresolved because the upstream author
construction code was not released. These distinct policies are tracked in
`code/config/estimation_preprocessing.json`; applying both an upstream
transformation and the same author-estimator option is prohibited.

Pass condition: every formation-date portfolio has zero net weight and unit
gross weight before daily drift; the size screen and missing-weight rules are
audited; daily returns reconcile to holdings; market betas and volatility
scaling satisfy predeclared tolerances.

### Gate 5 - nonlinear characteristics

Construct all pairwise first-order interactions plus squares and cubes. After
interaction, renormalize but do not rerank.

- 50 base anomalies -> 1,375 managed portfolios.
- 80 base WFR characteristics -> 3,400 managed portfolios.
- Use two-fold contiguous cross-validation for interaction models; use
  three-fold contiguous cross-validation otherwise.

Pass condition: names, counts, ordering, weights, and sample start dates match
the specification exactly.

### Gate 6 - estimation and paper outputs

Reuse substantially as released:

- `cross_validate.m`, `cvpartition_contiguous.m`;
- `elasticnet_sdf_HJdist.m`, `l2est.m`;
- `larsen.m`, `cholinsert.m`, `choldelete.m`;
- `regcov.m`, `demarket.m` and parameter helpers.

Refactor only through tested wrappers:

- `scs_main.m` into deterministic drivers;
- `SCS_L2est.m` and `SCS_L1L2est.m` to return and export all results;
- loaders to accept frozen and reconstructed data contracts.

The required output matrix is:

| Source | Required outputs |
| --- | --- |
| Main paper | Figures 1-8 and Tables 1-4 |
| Internet Appendix | Figures 1-5 and Tables 1-3 |

Each output receives a status: exact author-code reproduction, rebuilt-data
replication, or current-vintage extension. These statuses may not be mixed in a
single table without explicit labels.

The complete 20-item registry is `code/config/replication_targets.json`.
`code/python/check_replication_targets.py` marks a target verified only when
its numerical data, rendered artifact, and passing `verification.json` all
exist. File presence alone is not completion evidence.

### Gate 7 - withheld-sample tests

Estimate market betas, penalties, and SDF coefficients using data through 2004.
Freeze them, construct MVE returns in 2005-2017, and reproduce Table 4 against
CAPM, FF6, a five-factor characteristic-sparse model, and an at-most-five-PC
model.

Pass condition: no post-2004 observation influences selection or estimation,
and all four benchmark regressions are generated from frozen pre-2005 choices.

## Validation policy

Before comparing results, create `code/config/tolerances.json`. Exact schema,
dates, labels, counts, and combinatorial portfolio totals require exact matches.
Floating-point identities and author-code regressions use tight numerical
tolerances. Published tables are rounded, so rebuilt-data results are compared
both to unrounded frozen-code outputs where available and to the printed
precision. Tolerances are never relaxed after inspecting a failed result
without a documented methodological reason.

Every stage must fail loudly on:

- missing or renamed required columns;
- duplicate declared keys;
- unexpected date gaps or reversed coverage;
- unit changes, including percentages versus decimals;
- look-ahead joins;
- changes in portfolio counts or ordering;
- non-finite estimator inputs;
- any attempt to write raw observations into a tracked path.

## Execution order

1. Run the metadata-only inspection and commit the manifests.
2. Run `code/matlab/drivers/run_author_smoke.m`, then freeze and test the
   included author benchmark using the committed case configuration and
   tolerances.
3. Lock raw-data contracts and implement standardized ingestion.
4. Implement and validate the 50 anomaly characteristics.
5. Construct anomaly portfolios and match Appendix Table 1.
6. Implement WFR and match Appendix Table 2.
7. Implement interactions and Appendix Table 3.
8. Reproduce main-paper Figures 1-8 and Tables 1-3.
9. Run the strictly withheld Table 4 test.
10. Only after historical acceptance, run the current-vintage extension.
