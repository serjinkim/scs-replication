# Same as extract_observed.py for Jan 1971 - Dec 2025, into work/wfr-observed/.
# Needs data/raw/wrds/scs_crsp_daily_1963_latest.csv. Run from the repository root.
from pathlib import Path
from struct import Struct
from math import isfinite
raw=Path('./data/raw/wrds/scs_crsp_daily_1963_latest.csv')
target=Path('work/wfr-observed')
target.mkdir(exist_ok=True)
pack=Struct('<iid').pack
files={}
last=None
observed=0
try:
 with raw.open('rb',buffering=2**20) as source:
  header=next(source).strip().split(b',')
  assert header[0]==b'PERMNO' and header[4]==b'DlyCalDt' and header[-2]==b'DlyRet'
  for line in source:
   row=line.split(b',',5)
   date=row[4]
   if date<b'1971-01-01' or date>b'2025-12-31':continue
   key=(row[0],date)
   value=row[5].rsplit(b',',2)[-2]
   if key==last:
    assert value==previous_value,key
    continue
   last=key
   previous_value=value
   if not value:continue
   ret=float(value)
   if not isfinite(ret) or ret < -1:continue
   year=date[:4].decode()
   if year not in files:files[year]=(target/(year+'.bin')).open('wb',buffering=2**20)
   files[year].write(pack(int(row[0]),int(date.replace(b'-',b'')),ret))
   observed+=1
finally:
 for stream in files.values():stream.close()
print(f'Observed CRSP stock-date returns: {observed:,}')
(target/'ready.txt').write_text(f'{observed}\n',encoding='ascii')
