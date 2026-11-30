# Replication notes

## Preserved implementation

- `scs-og-code/` is the frozen reference release.
- Estimation calls the released `SCS_L2est`, `elasticnet_sdf_HJdist`,
  cross-validation, and supporting routines.
- The compatibility copy only fixes the L1/L2 function name, returns arrays
  already computed by the release, and honors the existing no-plot option.

## Author-code discrepancies

1. `scs_main.m` calls L2-only estimation for FF25 and interaction cases even
   though Main Figures 1 and 7-8 use the dual-penalty specification. Explicit
   drivers call the released L1/L2 routine.
2. `SCS_L1L2est.m` declares its function as `SCS_L2est`, assigns its return
   structure before computing L1 results, and never returns the updated
   structure. The audited compatibility copy repairs those interface defects.
3. The released coefficient-table formatter hardcodes 10 rows. Main Tables
   1-3 contain 11, so the wrapper selects 11 rows from the returned coefficient
   and standard-error arrays.
4. The release has no WFR/nonlinear construction code and no complete Main
   Table 4 driver. Those pieces are implemented outside the author directory.
5. Main Figures 2, 4, and 6 in the paper add isolated comparison overlays
   (the FF benchmark point and, in Figure 4, Pástor-Stambaugh proportional
   shrinkage) for which the release exposes no reusable result. The generated
   figures reproduce the author estimator's IS/OOS, uncertainty, and sparsity
   curves but do not invent these comparison overlays.

## Paper/appendix ambiguities preserved or disclosed

- Appendix D writes debt issuance as `1[DLTISS <= 0]` but describes the
  indicator as identifying issuance. The code preserves the displayed formula.
- The SUE equation uses `IBQ`, while the prose refers to earnings per share.
  The code preserves the equation.
- The Appendix does not state the FINRA public-availability convention.
  The implementation uses the final observation available before formation.
- The inventoried CRSP CIZ `ShrOut` field is treated as the split-adjusted
  shares series needed for issuance signals. This must be confirmed against
  the teammate's WRDS query metadata.
- Annual book equity follows the standard Fama-French preferred-stock
  hierarchy (`PSTKRV`, then `PSTKL`, then `PSTK`) because Appendix D names
  book equity but does not restate its construction. Stockholders' equity
  uses `SEQ`, then `CEQ + PSTK`, then `AT - LT`; quarterly book equity applies
  the analogous `SEQQ`/`CEQQ`/`ATQ-LTQ` hierarchy and subtracts `PSTKQ`.
- The IVOL FF3 regression uses the CRSP security return less the daily
  risk-free rate. Appendix D states the FF3 regression but does not spell out
  the excess-return conversion; this is the conventional FF3 interpretation.
- The beta-arbitrage regression likewise uses excess security and CRSP
  equal-weighted-index returns over the stated 60-month (minimum 36-month)
  window.
- The paper does not identify the Main Table 4 standard-error estimator. The
  code reports conventional OLS intercept standard errors and labels that
  choice; it must not be presented as confirmed author behavior.
- Appendix Tables 1-2 say managed returns are scaled to the in-sample market
  volatility but do not separately state the scaling window for the fully
  withheld Table 4 exercise. Because the paper says the entire estimation is
  based only on data through 2004, the Table 4 wrapper re-scales every
  candidate return using the pre-2005 window. Main-sample results retain the
  full paper-sample scaling.
- CCM link filters (`LC`, `LU`, `LS`; primary `P` or `C`) are explicit in the
  configuration. Any remaining multiple valid PERMNOs cause a hard error.
- The CRSP universe is restricted at the formation date to active US common
  equity (`USIncFlg=Y`, `SecurityType=EQTY`, `SecuritySubType=COM`,
  `ShareType=NS`, `TradingStatusFlg=A`) using the effective-dated security
  history. The paper says “US firms in CRSP” but does not list CRSP codes.
- Compustat observations use consolidated industrial-format standardized USD
  statements (`CONSOL=C`, `INDFMT=INDL`, `DATAFMT=STD`, currency `USD`). The
  downloaded files may retain other formats/currencies; they are filtered in
  code rather than assumed absent.
- WFR observations use the latest `public_date` no later than the prior
  month-end. This applies the Appendix's one-month information lag to the
  supplied monthly WRDS ratio panel.
- A held stock with a missing daily return causes a hard error. No zero-return
  or delisting-return substitution is made without an authoritative rule.

## Extension design

- `scratch_paper`: reconstructed inputs truncated at December 2017.
- `combined`: the original procedure and CV are re-estimated through the latest
  common date.
- `extension_oos`: market betas, PC rotations, scaling, penalties, and SDF
  coefficients are learned no later than December 2017 and then evaluated on
  2018 through the latest common date.

This separation avoids describing a combined-sample re-estimation as a true
out-of-sample test.
