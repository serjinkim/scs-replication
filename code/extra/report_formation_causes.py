# Why each undefined anomaly date is undefined.
# Needs outputs/anomaly-undefined-dates.csv (report_weight_audit.py) and
# work/formation-cause-detail.csv (diagnose_formation_coverage).
# Writes outputs/anomaly-undefined-date-causes.csv and -base-signal-summary.csv.
import csv,collections
from pathlib import Path
root=Path('outputs')
with (root/'anomaly-undefined-dates.csv').open(newline='',encoding='utf-8-sig') as f:
 expected={(r['dataset'],r['date']) for r in csv.DictReader(f)}
causes=collections.defaultdict(set)
base=collections.defaultdict(list)
totals=collections.defaultdict(set)
with Path('work/formation-cause-detail.csv').open(newline='',encoding='utf-8-sig') as f:
 for r in csv.DictReader(f):
  date=r['date']; name=r['portfolio']; fail=r['failure']; detail=r['detail']
  datasets=['anomaly1375']
  if r['base_portfolio']=='1': datasets.append('anomaly50')
  for sid in datasets:
   if (sid,date) in expected:
    causes[sid,date].add(fail)
    totals[sid,fail].add(date)
    if r['base_portfolio']=='1':
     base[sid,name,fail,detail].append((date,r['eligible_finite_stocks'],r['all_finite_stocks']))
assert set(causes)==expected,(len(causes),len(expected),sorted(expected-set(causes))[:10])
with (root/'anomaly-undefined-date-causes.csv').open('w',newline='',encoding='utf8') as f:
 w=csv.writer(f);w.writerow(['dataset','date','causes'])
 for (sid,date),v in sorted(causes.items()):w.writerow([sid,date,'; '.join(sorted(v))])
with (root/'anomaly-undefined-base-signal-summary.csv').open('w',newline='',encoding='utf8') as f:
 w=csv.writer(f);w.writerow(['dataset','portfolio','failure','detail','trading_dates','first_date','last_date','min_eligible_finite_stocks','max_eligible_finite_stocks','min_all_finite_stocks','max_all_finite_stocks'])
 for (sid,name,fail,detail),v in sorted(base.items(),key=lambda x:-len(x[1])):
  eligible=[int(x[1]) for x in v]; all_stocks=[int(x[2]) for x in v]
  w.writerow([sid,name,fail,detail,len(v),min(x[0] for x in v),max(x[0] for x in v),min(eligible),max(eligible),min(all_stocks),max(all_stocks)])
for k,v in sorted(totals.items()):print(k,len(v),min(v),max(v))
for k,v in sorted(base.items(),key=lambda x:-len(x[1]))[:20]:print(k,len(v),v[0],v[-1])
print('exact match:',len(expected))
