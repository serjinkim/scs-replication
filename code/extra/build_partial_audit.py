# Coverage of the managed portfolio CSVs in data/processed/managed_portfolios.
# Writes outputs/available-samples/coverage.csv and preparation_manifest.json.
import csv
import json
from datetime import datetime
from pathlib import Path

repo = Path(".")
inputs = repo / "data/processed/managed_portfolios"
out = Path("outputs/available-samples")
out.mkdir(exist_ok=True)
exclusion = {
    "date": "1933-08-04",
    "affected_series": "All 25 FF25 portfolios (missing: SMALL LoBM)",
    "reason": "Ken French value-weighted daily CSV marks SMALL LoBM missing (-99.99); complete-case deletion preserves a common sample.",
}
coverage = []
for dataset in ("ff25", "anomaly50", "anomaly1375"):
    for variant in ("paper", "combined", "frozen_extended"):
        path = inputs / f"managed_portfolios_{dataset}_d_{variant}.csv"
        if not path.is_file():
            continue
        with path.open(newline="", encoding="utf-8-sig") as file:
            rows = csv.reader(file)
            names = next(rows)
            first = last = None
            count = 0
            for row in rows:
                date = datetime.strptime(row[0], "%m/%d/%Y").date()
                if dataset == "ff25":
                    assert date.isoformat() != exclusion["date"]
                first = date if first is None else first
                last = date
                count += 1
        assert count > 0
        ff25 = dataset == "ff25"
        coverage.append({
            "dataset": dataset, "variant": variant,
            "factor_count": len(names) - 3, "observations": count,
            "first_date": first.isoformat(), "last_date": last.isoformat(),
            "excluded_date": exclusion["date"] if ff25 else "",
            "excluded_series": exclusion["affected_series"] if ff25 else "",
            "exclusion_reason": exclusion["reason"] if ff25 else "",
        })
with (out / "coverage.csv").open("w", newline="", encoding="utf-8") as file:
    writer = csv.DictWriter(file, fieldnames=list(coverage[0]))
    writer.writeheader()
    writer.writerows(coverage)
manifest = {
    "status": "partial_preparation",
    "description": "Coverage of the managed portfolios actually written and verified locally.",
    "source": "Ken French and WRDS inputs supplied for the SCS replication.",
    "ff25": {"excluded_trading_dates": [exclusion]},
    "wfr_source_gap": {
        "ratio_first_public_date": "1970-01-31",
        "first_possible_return_month": "1970-02",
        "wfr80_paper_start": "1964-09",
        "wfr3400_paper_start": "1968-09",
        "reason": "The supplied WRDS public-date history starts after both original WFR sample starts.",
    },
    "coverage_rows": len(coverage),
    "observed_variants": coverage,
}
(out / "preparation_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
