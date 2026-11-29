# Data layout

The current executor instructions and commit-safe metadata rules are in
[`HANDOFF.md`](HANDOFF.md).

Downloaded and licensed data must remain local and must not be committed to
this public repository.

```text
data/
├── external/
│   └── ken_french/                 Public Ken French downloads
├── raw/
│   └── wrds/
│       ├── ccm/                    CRSP/Compustat link history
│       ├── compustat/
│       │   ├── annual/             Fundamentals Annual
│       │   └── quarterly/          Fundamentals Quarterly
│       ├── crsp/
│       │   ├── daily/              Daily CIZ security returns
│       │   ├── indexes/            Daily market index returns
│       │   ├── monthly/            Monthly CIZ security data
│       │   └── security_info/      Security information history
│       ├── financial_ratios/       WRDS Firm-Level Financial Ratios
│       └── short_interest/         FINRA Short Interest by WRDS
├── interim/                        Rebuildable merged panels and signals
├── processed/
│   └── managed_portfolios/         Model-ready managed portfolio returns
└── manifests/                      Shareable schemas, checksums, and coverage
```

Keep WRDS files compressed in their matching `raw/wrds` directory. Put Ken
French archives in `external/ken_french`. The pipeline will write rebuildable
intermediate files to `interim` and model inputs to `processed`.

Only metadata that contains no licensed observations may be committed under
`manifests`. Raw data, sample rows, firm-level extracts, and reconstructed
return panels must stay private.
