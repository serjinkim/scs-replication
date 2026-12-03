# List the anomaly50/1375 dates with an undefined portfolio or missing market data.
# Needs outputs/anomaly-weight-coverage-by-date.csv (run_weight_coverage) and
# outputs/adjusted-date_exclusions.csv; writes outputs/anomaly-undefined-dates.csv.
import csv
from pathlib import Path
p=Path('outputs')
with (p/'anomaly-weight-coverage-by-date.csv').open(newline='',encoding='utf-8-sig') as f:
 rows=list(csv.DictReader(f))
with (p/'adjusted-date_exclusions.csv').open(newline='',encoding='utf-8-sig') as f:
 old={(r['affected_series'],r['date']) for r in csv.DictReader(f)}
with (p/'anomaly-undefined-dates.csv').open('w',newline='',encoding='utf-8') as f:
 w=csv.writer(f)
 w.writerow(['dataset','date','reason'])
 for name,start in [('anomaly50','1973-11-01'),('anomaly1375','1974-02-01')]:
  counts={}
  recovered=[]
  for r in rows:
   date=r['date']
   if date<start:continue
   v=r[f'{name}_max_missing_leg_share']
   if v in ('Inf','NaN',''):
    reason='Missing market input' if r['market_ok']=='0' else 'At least one portfolio had invalid formation weights or an undefined long or short leg'
    counts[reason]=counts.get(reason,0)+1
    w.writerow([name,date,reason])
   elif float(v)<=1e-12 and (name,date) in old:
    recovered.append(date)
  print(name,counts,'previously excluded dates now passing zero tolerance:',len(recovered),recovered[:5])
