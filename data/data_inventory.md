# Data Inventory

Generated on: 2026-11-30 08:44:55
Data directory: `E:\AP_Project\downloads`
Total number of files: 10

## Dataset Summary

| File Name | Rows | Columns |
| --- | ---: | ---: |
| scs_ccm_link_history.csv.gz | 39,770 | 12 |
| scs_compustat_funda_1950_latest.csv.gz | 600,335 | 71 |
| scs_compustat_fundq_1960_latest.csv.gz | 2,143,187 | 59 |
| scs_crsp_daily_1963_latest.csv.gz | 101,122,105 | 10 |
| scs_crsp_daily_indices_1963_latest.csv.gz | 15,856 | 5 |
| scs_crsp_monthly_1925_latest.csv.gz | 5,307,138 | 20 |
| scs_crsp_security_info_history.csv.gz | 40,518 | 15 |
| scs_short_interest_1973_2024.csv.gz | 4,770,658 | 9 |
| scs_short_interest_combined_1973_2025.csv.gz | 5,264,086 | 8 |
| scs_wrds_finratios_monthly_1963_latest.csv.gz | 3,072,264 | 78 |

---

## 1. scs_ccm_link_history.csv.gz

- **File path:** `scs_ccm_link_history.csv.gz`
- **Dimensions:** 39,770 × 12
- **Number of rows:** 39,770
- **Number of columns:** 12

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `gvkey` | `int64` |
| 2 | `tic` | `str` |
| 3 | `cusip` | `str` |
| 4 | `cik` | `float64` |
| 5 | `LINKPRIM` | `str` |
| 6 | `LIID` | `str` |
| 7 | `LINKTYPE` | `str` |
| 8 | `LPERMNO` | `int64` |
| 9 | `LPERMCO` | `int64` |
| 10 | `LINKDT` | `str` |
| 11 | `LINKENDDT` | `str` |
| 12 | `CONM` | `str` |

---

## 2. scs_compustat_funda_1950_latest.csv.gz

- **File path:** `scs_compustat_funda_1950_latest.csv.gz`
- **Dimensions:** 600,335 × 71
- **Number of rows:** 600,335
- **Number of columns:** 71

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `costat` | `str` |
| 2 | `curcd` | `str` |
| 3 | `datafmt` | `str` |
| 4 | `indfmt` | `str` |
| 5 | `consol` | `str` |
| 6 | `tic` | `str` |
| 7 | `datadate` | `str` |
| 8 | `gvkey` | `int64` |
| 9 | `conm` | `str` |
| 10 | `cusip` | `str` |
| 11 | `cik` | `float64` |
| 12 | `fyr` | `int64` |
| 13 | `fic` | `str` |
| 14 | `naics` | `float64` |
| 15 | `sic` | `int64` |
| 16 | `ajex` | `float64` |
| 17 | `fyear` | `int64` |
| 18 | `aco` | `float64` |
| 19 | `act` | `float64` |
| 20 | `ao` | `float64` |
| 21 | `ap` | `float64` |
| 22 | `at` | `float64` |
| 23 | `ceq` | `float64` |
| 24 | `che` | `float64` |
| 25 | `dlc` | `float64` |
| 26 | `dltt` | `float64` |
| 27 | `intan` | `float64` |
| 28 | `invt` | `float64` |
| 29 | `lco` | `float64` |
| 30 | `lct` | `float64` |
| 31 | `lo` | `float64` |
| 32 | `lt` | `float64` |
| 33 | `mib` | `float64` |
| 34 | `ppegt` | `float64` |
| 35 | `ppent` | `float64` |
| 36 | `pstk` | `float64` |
| 37 | `pstkl` | `float64` |
| 38 | `pstkrv` | `float64` |
| 39 | `rect` | `float64` |
| 40 | `seq` | `float64` |
| 41 | `txditc` | `float64` |
| 42 | `txp` | `float64` |
| 43 | `cogs` | `float64` |
| 44 | `dp` | `float64` |
| 45 | `dvc` | `float64` |
| 46 | `dvp` | `float64` |
| 47 | `dvt` | `float64` |
| 48 | `ebit` | `float64` |
| 49 | `ebitda` | `float64` |
| 50 | `gp` | `float64` |
| 51 | `ib` | `float64` |
| 52 | `ni` | `float64` |
| 53 | `oiadp` | `float64` |
| 54 | `oibdp` | `float64` |
| 55 | `pi` | `float64` |
| 56 | `revt` | `float64` |
| 57 | `sale` | `float64` |
| 58 | `txt` | `float64` |
| 59 | `xad` | `float64` |
| 60 | `xint` | `float64` |
| 61 | `xrd` | `float64` |
| 62 | `xsga` | `float64` |
| 63 | `capx` | `float64` |
| 64 | `dltis` | `float64` |
| 65 | `oancf` | `float64` |
| 66 | `prstkc` | `float64` |
| 67 | `sstk` | `float64` |
| 68 | `csho` | `float64` |
| 69 | `emp` | `float64` |
| 70 | `prcc_f` | `float64` |
| 71 | `sich` | `float64` |

---

## 3. scs_compustat_fundq_1960_latest.csv.gz

- **File path:** `scs_compustat_fundq_1960_latest.csv.gz`
- **Dimensions:** 2,143,187 × 59
- **Number of rows:** 2,143,187
- **Number of columns:** 59

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `costat` | `str` |
| 2 | `curcdq` | `str` |
| 3 | `datafmt` | `str` |
| 4 | `indfmt` | `str` |
| 5 | `consol` | `str` |
| 6 | `tic` | `str` |
| 7 | `datadate` | `str` |
| 8 | `gvkey` | `int64` |
| 9 | `conm` | `str` |
| 10 | `cusip` | `str` |
| 11 | `cik` | `float64` |
| 12 | `fyr` | `int64` |
| 13 | `fic` | `str` |
| 14 | `naics` | `float64` |
| 15 | `sic` | `int64` |
| 16 | `ajexq` | `float64` |
| 17 | `fqtr` | `int64` |
| 18 | `fyearq` | `int64` |
| 19 | `rdq` | `str` |
| 20 | `acoq` | `float64` |
| 21 | `actq` | `float64` |
| 22 | `aoq` | `float64` |
| 23 | `apq` | `float64` |
| 24 | `atq` | `float64` |
| 25 | `ceqq` | `float64` |
| 26 | `cheq` | `float64` |
| 27 | `cogsq` | `float64` |
| 28 | `cshoq` | `float64` |
| 29 | `dlcq` | `float64` |
| 30 | `dlttq` | `float64` |
| 31 | `dpq` | `float64` |
| 32 | `ibq` | `float64` |
| 33 | `intanq` | `float64` |
| 34 | `invtq` | `float64` |
| 35 | `lcoq` | `float64` |
| 36 | `lctq` | `float64` |
| 37 | `loq` | `float64` |
| 38 | `ltq` | `float64` |
| 39 | `mibq` | `float64` |
| 40 | `niq` | `float64` |
| 41 | `oiadpq` | `float64` |
| 42 | `oibdpq` | `float64` |
| 43 | `piq` | `float64` |
| 44 | `ppegtq` | `float64` |
| 45 | `ppentq` | `float64` |
| 46 | `pstkq` | `float64` |
| 47 | `pstkrq` | `float64` |
| 48 | `rectq` | `float64` |
| 49 | `revtq` | `float64` |
| 50 | `saleq` | `float64` |
| 51 | `seqq` | `float64` |
| 52 | `txditcq` | `float64` |
| 53 | `txtq` | `float64` |
| 54 | `xintq` | `float64` |
| 55 | `xsgaq` | `float64` |
| 56 | `capxy` | `float64` |
| 57 | `oancfy` | `float64` |
| 58 | `prccq` | `float64` |
| 59 | `prclq` | `float64` |

---

## 4. scs_crsp_daily_1963_latest.csv.gz

- **File path:** `scs_crsp_daily_1963_latest.csv.gz`
- **Dimensions:** 101,122,105 × 10
- **Number of rows:** 101,122,105
- **Number of columns:** 10

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `PERMNO` | `int64` |
| 2 | `HdrCUSIP` | `object` |
| 3 | `Ticker` | `str` |
| 4 | `PERMCO` | `int64` |
| 5 | `DlyCalDt` | `str` |
| 6 | `DlyDelFlg` | `str` |
| 7 | `DlyPrc` | `float64` |
| 8 | `DlyPrcFlg` | `str` |
| 9 | `DlyRet` | `float64` |
| 10 | `DlyRetx` | `float64` |

---

## 5. scs_crsp_daily_indices_1963_latest.csv.gz

- **File path:** `scs_crsp_daily_indices_1963_latest.csv.gz`
- **Dimensions:** 15,856 × 5
- **Number of rows:** 15,856
- **Number of columns:** 5

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `dlycaldt` | `str` |
| 2 | `vwretd` | `float64` |
| 3 | `vwretx` | `float64` |
| 4 | `ewretd` | `float64` |
| 5 | `ewretx` | `float64` |

---

## 6. scs_crsp_monthly_1925_latest.csv.gz

- **File path:** `scs_crsp_monthly_1925_latest.csv.gz`
- **Dimensions:** 5,307,138 × 20
- **Number of rows:** 5,307,138
- **Number of columns:** 20

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `PERMNO` | `int64` |
| 2 | `HdrCUSIP` | `str` |
| 3 | `CUSIP` | `str` |
| 4 | `PrimaryExch` | `str` |
| 5 | `TradingStatusFlg` | `str` |
| 6 | `USIncFlg` | `str` |
| 7 | `SecurityType` | `str` |
| 8 | `SecuritySubType` | `str` |
| 9 | `ShareType` | `str` |
| 10 | `Ticker` | `str` |
| 11 | `PERMCO` | `int64` |
| 12 | `NAICS` | `int64` |
| 13 | `MthCalDt` | `str` |
| 14 | `MthPrc` | `float64` |
| 15 | `MthCap` | `float64` |
| 16 | `MthPrevCap` | `float64` |
| 17 | `MthRet` | `float64` |
| 18 | `MthRetx` | `float64` |
| 19 | `MthVol` | `float64` |
| 20 | `ShrOut` | `float64` |

---

## 7. scs_crsp_security_info_history.csv.gz

- **File path:** `scs_crsp_security_info_history.csv.gz`
- **Dimensions:** 40,518 × 15
- **Number of rows:** 40,518
- **Number of columns:** 15

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `primaryexch` | `str` |
| 2 | `permno` | `int64` |
| 3 | `secinfostartdt` | `str` |
| 4 | `secinfoenddt` | `str` |
| 5 | `cusip` | `str` |
| 6 | `tradingstatusflg` | `str` |
| 7 | `usincflg` | `str` |
| 8 | `securitytype` | `str` |
| 9 | `securitysubtype` | `str` |
| 10 | `sharetype` | `str` |
| 11 | `ticker` | `str` |
| 12 | `permco` | `int64` |
| 13 | `siccd` | `int64` |
| 14 | `naics` | `int64` |
| 15 | `issuernm` | `str` |

---

## 8. scs_short_interest_1973_2024.csv.gz

- **File path:** `scs_short_interest_1973_2024.csv.gz`
- **Dimensions:** 4,770,658 × 9
- **Number of rows:** 4,770,658
- **Number of columns:** 9

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `tic` | `str` |
| 2 | `datadate` | `str` |
| 3 | `gvkey` | `float64` |
| 4 | `conm` | `str` |
| 5 | `cik` | `float64` |
| 6 | `iid` | `int64` |
| 7 | `shortint` | `float64` |
| 8 | `shortintadj` | `float64` |
| 9 | `splitadjdate` | `str` |

---

## 9. scs_short_interest_combined_1973_2025.csv.gz

- **File path:** `scs_short_interest_combined_1973_2025.csv.gz`
- **Dimensions:** 5,264,086 × 8
- **Number of rows:** 5,264,086
- **Number of columns:** 8

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `permno` | `float64` |
| 2 | `short_date` | `str` |
| 3 | `available_date` | `object` |
| 4 | `short_shares` | `int64` |
| 5 | `source` | `str` |
| 6 | `available_date_source` | `object` |
| 7 | `match_status` | `str` |
| 8 | `duplicate_permno_date` | `bool` |

---

## 10. scs_wrds_finratios_monthly_1963_latest.csv.gz

- **File path:** `scs_wrds_finratios_monthly_1963_latest.csv.gz`
- **Dimensions:** 3,072,264 × 78
- **Number of rows:** 3,072,264
- **Number of columns:** 78

### Column Information

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `gvkey` | `int64` |
| 2 | `permno` | `int64` |
| 3 | `adate` | `str` |
| 4 | `qdate` | `str` |
| 5 | `public_date` | `str` |
| 6 | `CAPEI` | `float64` |
| 7 | `bm` | `float64` |
| 8 | `evm` | `float64` |
| 9 | `pe_op_basic` | `float64` |
| 10 | `pe_op_dil` | `float64` |
| 11 | `pe_exi` | `float64` |
| 12 | `pe_inc` | `float64` |
| 13 | `ps` | `float64` |
| 14 | `pcf` | `float64` |
| 15 | `dpr` | `float64` |
| 16 | `npm` | `float64` |
| 17 | `opmbd` | `float64` |
| 18 | `opmad` | `float64` |
| 19 | `gpm` | `float64` |
| 20 | `ptpm` | `float64` |
| 21 | `cfm` | `float64` |
| 22 | `roa` | `float64` |
| 23 | `roe` | `float64` |
| 24 | `roce` | `float64` |
| 25 | `efftax` | `float64` |
| 26 | `aftret_eq` | `float64` |
| 27 | `aftret_invcapx` | `float64` |
| 28 | `aftret_equity` | `float64` |
| 29 | `pretret_noa` | `float64` |
| 30 | `pretret_earnat` | `float64` |
| 31 | `GProf` | `float64` |
| 32 | `equity_invcap` | `float64` |
| 33 | `debt_invcap` | `float64` |
| 34 | `totdebt_invcap` | `float64` |
| 35 | `capital_ratio` | `float64` |
| 36 | `int_debt` | `float64` |
| 37 | `int_totdebt` | `float64` |
| 38 | `cash_lt` | `float64` |
| 39 | `invt_act` | `float64` |
| 40 | `rect_act` | `float64` |
| 41 | `debt_at` | `float64` |
| 42 | `debt_ebitda` | `float64` |
| 43 | `short_debt` | `float64` |
| 44 | `curr_debt` | `float64` |
| 45 | `lt_debt` | `float64` |
| 46 | `profit_lct` | `float64` |
| 47 | `ocf_lct` | `float64` |
| 48 | `cash_debt` | `float64` |
| 49 | `fcf_ocf` | `float64` |
| 50 | `lt_ppent` | `float64` |
| 51 | `dltt_be` | `float64` |
| 52 | `debt_assets` | `float64` |
| 53 | `debt_capital` | `float64` |
| 54 | `de_ratio` | `float64` |
| 55 | `intcov` | `float64` |
| 56 | `intcov_ratio` | `float64` |
| 57 | `cash_ratio` | `float64` |
| 58 | `quick_ratio` | `float64` |
| 59 | `curr_ratio` | `float64` |
| 60 | `cash_conversion` | `float64` |
| 61 | `inv_turn` | `float64` |
| 62 | `at_turn` | `float64` |
| 63 | `rect_turn` | `float64` |
| 64 | `pay_turn` | `float64` |
| 65 | `sale_invcap` | `float64` |
| 66 | `sale_equity` | `float64` |
| 67 | `sale_nwc` | `float64` |
| 68 | `rd_sale` | `float64` |
| 69 | `adv_sale` | `float64` |
| 70 | `staff_sale` | `float64` |
| 71 | `accrual` | `float64` |
| 72 | `ptb` | `float64` |
| 73 | `PEG_trailing` | `float64` |
| 74 | `divyield` | `str` |
| 75 | `PEG_1yrforward` | `float64` |
| 76 | `PEG_ltgforward` | `float64` |
| 77 | `Ticker` | `str` |
| 78 | `CUSIP` | `str` |

---

---

# Serjin Data Inventory

Total number of CSV files: 9 (plus `Siccodes49.txt`)

## Dataset Summary

| File Name | Table No. | Frequency | Rows | Columns |
| --- | ---: | --- | ---: | ---: |
| 25_Portfolios_5x5_Daily.csv | 1 | Daily | 26,338 | 26 |
| 25_Portfolios_5x5_Daily.csv | 2 | Daily | 26,338 | 26 |
| 25_Portfolios_5x5_Daily.csv | 3 | Daily | 26,338 | 26 |
| 25_Portfolios_5x5_Daily.csv | 4 | Daily | 26,338 | 26 |
| 25_Portfolios_5x5.csv | 1 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 2 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 3 | Annual | 99 | 26 |
| 25_Portfolios_5x5.csv | 4 | Annual | 99 | 26 |
| 25_Portfolios_5x5.csv | 5 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 6 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 7 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 8 | Monthly | 1,203 | 26 |
| 25_Portfolios_5x5.csv | 9 | Monthly | 759 | 26 |
| 25_Portfolios_5x5.csv | 10 | Monthly | 759 | 26 |
| F-F_Research_Data_Factors_daily.csv | 1 | Daily | 26,338 | 5 |
| F-F_Research_Data_Factors.csv | 1 | Monthly | 1,203 | 5 |
| F-F_Research_Data_Factors.csv | 2 | Annual | 99 | 5 |
| 49_Industry_Portfolios.csv | 1 | Monthly | 1,203 | 50 |
| 49_Industry_Portfolios.csv | 2 | Monthly | 1,203 | 50 |
| 49_Industry_Portfolios.csv | 3 | Annual | 99 | 50 |
| 49_Industry_Portfolios.csv | 4 | Annual | 99 | 50 |
| 49_Industry_Portfolios.csv | 5 | Monthly | 1,203 | 50 |
| 49_Industry_Portfolios.csv | 6 | Monthly | 1,203 | 50 |
| 49_Industry_Portfolios.csv | 7 | Annual | 101 | 50 |
| 49_Industry_Portfolios.csv | 8 | Annual | 101 | 50 |
| F-F_Research_Data_5_Factors_2x3_daily.csv | 1 | Daily | 15,918 | 7 |
| F-F_Research_Data_5_Factors_2x3.csv | 1 | Monthly | 759 | 7 |
| F-F_Research_Data_5_Factors_2x3.csv | 2 | Annual | 62 | 7 |
| F-F_Momentum_Factor_daily.csv | 1 | Daily | 26,237 | 2 |
| F-F_Momentum_Factor.csv | 1 | Monthly | 1,197 | 2 |
| F-F_Momentum_Factor.csv | 2 | Annual | 99 | 2 |
| Siccodes49.txt | 1 | Static (text) | 598 SIC ranges | 49 industries |

---

## Detailed Dataset Information

### 1. ff25_5x5_daily_current

- **File name:** `25_Portfolios_5x5_Daily.csv`
- **File path:** `serjin_data/serjin_data/ff25_5x5_daily_current/25_Portfolios_5x5_Daily.csv`

- **Number of tables:** 4

#### Table 1: Average Value Weighted Returns -- Daily

- **Frequency:** Daily
- **Dimensions:** 26,338 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 2: Average Equal Weighted Returns -- Daily

- **Frequency:** Daily
- **Dimensions:** 26,338 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 3: Number of Firms in Portfolios

- **Frequency:** Daily
- **Dimensions:** 26,338 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `int64` |
| 3 | `ME1 BM2` | `int64` |
| 4 | `ME1 BM3` | `int64` |
| 5 | `ME1 BM4` | `int64` |
| 6 | `SMALL HiBM` | `int64` |
| 7 | `ME2 BM1` | `int64` |
| 8 | `ME2 BM2` | `int64` |
| 9 | `ME2 BM3` | `int64` |
| 10 | `ME2 BM4` | `int64` |
| 11 | `ME2 BM5` | `int64` |
| 12 | `ME3 BM1` | `int64` |
| 13 | `ME3 BM2` | `int64` |
| 14 | `ME3 BM3` | `int64` |
| 15 | `ME3 BM4` | `int64` |
| 16 | `ME3 BM5` | `int64` |
| 17 | `ME4 BM1` | `int64` |
| 18 | `ME4 BM2` | `int64` |
| 19 | `ME4 BM3` | `int64` |
| 20 | `ME4 BM4` | `int64` |
| 21 | `ME4 BM5` | `int64` |
| 22 | `BIG LoBM` | `int64` |
| 23 | `ME5 BM2` | `int64` |
| 24 | `ME5 BM3` | `int64` |
| 25 | `ME5 BM4` | `int64` |
| 26 | `BIG HiBM` | `int64` |

#### Table 4: Average Firm Size

- **Frequency:** Daily
- **Dimensions:** 26,338 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

---

### 2. ff25_5x5_monthly_current

- **File name:** `25_Portfolios_5x5.csv`
- **File path:** `serjin_data/serjin_data/ff25_5x5_monthly_current/25_Portfolios_5x5.csv`

- **Number of tables:** 10

#### Table 1: Average Value Weighted Returns -- Monthly

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 2: Average Equal Weighted Returns -- Monthly

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 3: Average Value Weighted Returns -- Annual

- **Frequency:** Annual
- **Dimensions:** 99 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 4: Average Equal Weighted Returns -- Annual

- **Frequency:** Annual
- **Dimensions:** 99 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 5: Number of Firms in Portfolios

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `int64` |
| 3 | `ME1 BM2` | `int64` |
| 4 | `ME1 BM3` | `int64` |
| 5 | `ME1 BM4` | `int64` |
| 6 | `SMALL HiBM` | `int64` |
| 7 | `ME2 BM1` | `int64` |
| 8 | `ME2 BM2` | `int64` |
| 9 | `ME2 BM3` | `int64` |
| 10 | `ME2 BM4` | `int64` |
| 11 | `ME2 BM5` | `int64` |
| 12 | `ME3 BM1` | `int64` |
| 13 | `ME3 BM2` | `int64` |
| 14 | `ME3 BM3` | `int64` |
| 15 | `ME3 BM4` | `int64` |
| 16 | `ME3 BM5` | `int64` |
| 17 | `ME4 BM1` | `int64` |
| 18 | `ME4 BM2` | `int64` |
| 19 | `ME4 BM3` | `int64` |
| 20 | `ME4 BM4` | `int64` |
| 21 | `ME4 BM5` | `int64` |
| 22 | `BIG LoBM` | `int64` |
| 23 | `ME5 BM2` | `int64` |
| 24 | `ME5 BM3` | `int64` |
| 25 | `ME5 BM4` | `int64` |
| 26 | `BIG HiBM` | `int64` |

#### Table 6: Average Market Cap

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 7: and BE(Fiscal Year t-1) is adjusted for net stock issuance to Dec t-1

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 8: and BE(Fiscal Year t-1) is adjusted for net stock issuance to Jun t

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 9: Where Mth is a month from June of t to June of t+1

- **Frequency:** Monthly
- **Dimensions:** 759 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

#### Table 10: Where Mth is a month from June of t to June of t+1

- **Frequency:** Monthly
- **Dimensions:** 759 × 26

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `SMALL LoBM` | `float64` |
| 3 | `ME1 BM2` | `float64` |
| 4 | `ME1 BM3` | `float64` |
| 5 | `ME1 BM4` | `float64` |
| 6 | `SMALL HiBM` | `float64` |
| 7 | `ME2 BM1` | `float64` |
| 8 | `ME2 BM2` | `float64` |
| 9 | `ME2 BM3` | `float64` |
| 10 | `ME2 BM4` | `float64` |
| 11 | `ME2 BM5` | `float64` |
| 12 | `ME3 BM1` | `float64` |
| 13 | `ME3 BM2` | `float64` |
| 14 | `ME3 BM3` | `float64` |
| 15 | `ME3 BM4` | `float64` |
| 16 | `ME3 BM5` | `float64` |
| 17 | `ME4 BM1` | `float64` |
| 18 | `ME4 BM2` | `float64` |
| 19 | `ME4 BM3` | `float64` |
| 20 | `ME4 BM4` | `float64` |
| 21 | `ME4 BM5` | `float64` |
| 22 | `BIG LoBM` | `float64` |
| 23 | `ME5 BM2` | `float64` |
| 24 | `ME5 BM3` | `float64` |
| 25 | `ME5 BM4` | `float64` |
| 26 | `BIG HiBM` | `float64` |

---

### 3. ff3_daily_current

- **File name:** `F-F_Research_Data_Factors_daily.csv`
- **File path:** `serjin_data/serjin_data/ff3_daily_current/F-F_Research_Data_Factors_daily.csv`

- **Number of tables:** 1

#### Table 1: Table 1

- **Frequency:** Daily
- **Dimensions:** 26,338 × 5

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RF` | `float64` |

---

### 4. ff3_monthly_current

- **File name:** `F-F_Research_Data_Factors.csv`
- **File path:** `serjin_data/serjin_data/ff3_monthly_current/F-F_Research_Data_Factors.csv`

- **Number of tables:** 2

#### Table 1: The annual TBill return is compounded from the monthly T-bill rates from January to December.

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 5

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RF` | `float64` |

#### Table 2: Annual Factors: January-December

- **Frequency:** Annual
- **Dimensions:** 99 × 5

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RF` | `float64` |

---

### 5. ff49_industry_definitions_current

- **File name:** `49_Industry_Portfolios.csv`
- **File path:** `serjin_data/serjin_data/ff49_industry_definitions_current/49_Industry_Portfolios.csv`

- **Number of tables:** 8

#### Table 1: Average Value Weighted Returns -- Monthly

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 2: Average Equal Weighted Returns -- Monthly

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 3: Average Value Weighted Returns -- Annual

- **Frequency:** Annual
- **Dimensions:** 99 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 4: Average Equal Weighted Returns -- Annual

- **Frequency:** Annual
- **Dimensions:** 99 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 5: Number of Firms in Portfolios

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `int64` |
| 3 | `Food` | `int64` |
| 4 | `Soda` | `int64` |
| 5 | `Beer` | `int64` |
| 6 | `Smoke` | `int64` |
| 7 | `Toys` | `int64` |
| 8 | `Fun` | `int64` |
| 9 | `Books` | `int64` |
| 10 | `Hshld` | `int64` |
| 11 | `Clths` | `int64` |
| 12 | `Hlth` | `int64` |
| 13 | `MedEq` | `int64` |
| 14 | `Drugs` | `int64` |
| 15 | `Chems` | `int64` |
| 16 | `Rubbr` | `int64` |
| 17 | `Txtls` | `int64` |
| 18 | `BldMt` | `int64` |
| 19 | `Cnstr` | `int64` |
| 20 | `Steel` | `int64` |
| 21 | `FabPr` | `int64` |
| 22 | `Mach` | `int64` |
| 23 | `ElcEq` | `int64` |
| 24 | `Autos` | `int64` |
| 25 | `Aero` | `int64` |
| 26 | `Ships` | `int64` |
| 27 | `Guns` | `int64` |
| 28 | `Gold` | `int64` |
| 29 | `Mines` | `int64` |
| 30 | `Coal` | `int64` |
| 31 | `Oil` | `int64` |
| 32 | `Util` | `int64` |
| 33 | `Telcm` | `int64` |
| 34 | `PerSv` | `int64` |
| 35 | `BusSv` | `int64` |
| 36 | `Hardw` | `int64` |
| 37 | `Softw` | `int64` |
| 38 | `Chips` | `int64` |
| 39 | `LabEq` | `int64` |
| 40 | `Paper` | `int64` |
| 41 | `Boxes` | `int64` |
| 42 | `Trans` | `int64` |
| 43 | `Whlsl` | `int64` |
| 44 | `Rtail` | `int64` |
| 45 | `Meals` | `int64` |
| 46 | `Banks` | `int64` |
| 47 | `Insur` | `int64` |
| 48 | `RlEst` | `int64` |
| 49 | `Fin` | `int64` |
| 50 | `Other` | `int64` |

#### Table 6: Average Firm Size

- **Frequency:** Monthly
- **Dimensions:** 1,203 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 7: Sum of BE / Sum of ME

- **Frequency:** Annual
- **Dimensions:** 101 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

#### Table 8: Value-Weighted Average of BE/ME

- **Frequency:** Annual
- **Dimensions:** 101 × 50

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Agric` | `float64` |
| 3 | `Food` | `float64` |
| 4 | `Soda` | `float64` |
| 5 | `Beer` | `float64` |
| 6 | `Smoke` | `float64` |
| 7 | `Toys` | `float64` |
| 8 | `Fun` | `float64` |
| 9 | `Books` | `float64` |
| 10 | `Hshld` | `float64` |
| 11 | `Clths` | `float64` |
| 12 | `Hlth` | `float64` |
| 13 | `MedEq` | `float64` |
| 14 | `Drugs` | `float64` |
| 15 | `Chems` | `float64` |
| 16 | `Rubbr` | `float64` |
| 17 | `Txtls` | `float64` |
| 18 | `BldMt` | `float64` |
| 19 | `Cnstr` | `float64` |
| 20 | `Steel` | `float64` |
| 21 | `FabPr` | `float64` |
| 22 | `Mach` | `float64` |
| 23 | `ElcEq` | `float64` |
| 24 | `Autos` | `float64` |
| 25 | `Aero` | `float64` |
| 26 | `Ships` | `float64` |
| 27 | `Guns` | `float64` |
| 28 | `Gold` | `float64` |
| 29 | `Mines` | `float64` |
| 30 | `Coal` | `float64` |
| 31 | `Oil` | `float64` |
| 32 | `Util` | `float64` |
| 33 | `Telcm` | `float64` |
| 34 | `PerSv` | `float64` |
| 35 | `BusSv` | `float64` |
| 36 | `Hardw` | `float64` |
| 37 | `Softw` | `float64` |
| 38 | `Chips` | `float64` |
| 39 | `LabEq` | `float64` |
| 40 | `Paper` | `float64` |
| 41 | `Boxes` | `float64` |
| 42 | `Trans` | `float64` |
| 43 | `Whlsl` | `float64` |
| 44 | `Rtail` | `float64` |
| 45 | `Meals` | `float64` |
| 46 | `Banks` | `float64` |
| 47 | `Insur` | `float64` |
| 48 | `RlEst` | `float64` |
| 49 | `Fin` | `float64` |
| 50 | `Other` | `float64` |

---

### 6. ff5_daily_current

- **File name:** `F-F_Research_Data_5_Factors_2x3_daily.csv`
- **File path:** `serjin_data/serjin_data/ff5_daily_current/F-F_Research_Data_5_Factors_2x3_daily.csv`

- **Number of tables:** 1

#### Table 1: Table 1

- **Frequency:** Daily
- **Dimensions:** 15,918 × 7

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RMW` | `float64` |
| 6 | `CMA` | `float64` |
| 7 | `RF` | `float64` |

---

### 7. ff5_monthly_current

- **File name:** `F-F_Research_Data_5_Factors_2x3.csv`
- **File path:** `serjin_data/serjin_data/ff5_monthly_current/F-F_Research_Data_5_Factors_2x3.csv`

- **Number of tables:** 2

#### Table 1: The annual TBill return is compounded from the monthly T-bill rates from January to December.

- **Frequency:** Monthly
- **Dimensions:** 759 × 7

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RMW` | `float64` |
| 6 | `CMA` | `float64` |
| 7 | `RF` | `float64` |

#### Table 2: Annual Factors: January-December

- **Frequency:** Annual
- **Dimensions:** 62 × 7

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mkt-RF` | `float64` |
| 3 | `SMB` | `float64` |
| 4 | `HML` | `float64` |
| 5 | `RMW` | `float64` |
| 6 | `CMA` | `float64` |
| 7 | `RF` | `float64` |

---

### 8. momentum_daily_current

- **File name:** `F-F_Momentum_Factor_daily.csv`
- **File path:** `serjin_data/serjin_data/momentum_daily_current/F-F_Momentum_Factor_daily.csv`

- **Number of tables:** 1

#### Table 1: Missing data are indicated by -99.99 or -999.

- **Frequency:** Daily
- **Dimensions:** 26,237 × 2

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mom` | `float64` |

---

### 9. momentum_monthly_current

- **File name:** `F-F_Momentum_Factor.csv`
- **File path:** `serjin_data/serjin_data/momentum_monthly_current/F-F_Momentum_Factor.csv`

- **Number of tables:** 2

#### Table 1: Missing data are indicated by -99.99 or -999.

- **Frequency:** Monthly
- **Dimensions:** 1,197 × 2

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mom` | `float64` |

#### Table 2: January-December

- **Frequency:** Annual
- **Dimensions:** 99 × 2

| No. | Column Name | Data Type |
| ---: | --- | --- |
| 1 | `Date` | `int64` |
| 2 | `Mom` | `float64` |

---

### 10. ff49_sic_codes_current

- **File name:** `Siccodes49.txt`
- **Source:** Ken French Data Library, "Detail for 49 Industry Portfolios" (SIC code definitions)
- **Format:** plain text, UTF-8, CRLF line endings, 695 lines, no header row
- **SHA-256:** `5d0c29b0325078ac3a51829840569af2d12eaed537328f979b6c56447c24827f`
- **Contents:** 49 industries, 598 SIC ranges; ranges do not overlap. SIC codes outside every range are unassigned (4,946 of 0-9999).
- **Repository copy:** the ranges are stored in `code/ff49_sic_map.csv`; the raw file is not needed to run the code.

Layout: an industry header line followed by its SIC ranges, separated by blank lines.

```text
 1 Agric  Agriculture
          0100-0199 Agricultural production - crops
          0200-0299 Agricultural production - livestock
...
49 Other  Almost Nothing
          4950-4959 Sanitary services
          4990-4991 Cogeneration - SM power producer
```

| No. | Field | Data Type | Description |
| ---: | --- | --- | --- |
| 1 | `industry_number` | `int` | 1-49, from the header line |
| 2 | `industry_code` | `str` | Short name (e.g. `Agric`); matches the `49_Industry_Portfolios.csv` column names case-insensitively |
| 3 | `sic_start` | `int` | First SIC code of the range (inclusive) |
| 4 | `sic_end` | `int` | Last SIC code of the range (inclusive) |
| 5 | description | `str` | Range description (not used by the code) |

---
