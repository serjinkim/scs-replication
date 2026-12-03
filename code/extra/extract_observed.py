# Write CRSP daily returns, Nov 1973 - Dec 2017, to work/coverage-observed/<year>.bin
# (int32 permno, int32 yyyymmdd, float64 ret per row) and ready.txt when done.
# Needs data/raw/wrds/scs_crsp_daily_1963_latest.csv. Run from the repository root.
from pathlib import Path
from struct import Struct
from math import isfinite
raw=Path('./data/raw/wrds/scs_crsp_daily_1963_latest.csv')
target=Path('work/coverage-observed')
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
   if date<b'1973-11-01' or date>b'2017-12-31':continue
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
