# LaTeX tables, figures and a preview .tex for Overleaf.
# Reads the results folder in src, writes into out. Missing or unavailable
# numbers are printed as '--'.
import csv, shutil, zipfile
from pathlib import Path
src=Path('SCS-local-delivery/Replication/results')
out=Path('overleaf_tables')
for sub in ('tables','figures'): (out/sub).mkdir(parents=True,exist_ok=True)
def read(path):
    with (src/path).open(encoding='utf-8-sig',newline='') as f: return list(csv.DictReader(f))
def esc(s):
    return ''.join({'_':r'\_','%':r'\%','&':r'\&','#':r'\#','$':r'\$','{':r'\{','}':r'\}'}.get(c,c) for c in str(s))
def num(v,scale=1): return f'{float(v)*scale:.2f}' if v not in ('',None) else '--'
def table(name,heads,rows,sources):
    assert all(len(r)==len(heads) for r in rows)
    lines=['% Source: '+p for p in sources]
    lines += [r'\begin{tabular}{'+'l'+'r'*(len(heads)-1)+'}',r'\hline']
    lines += [' & '.join(map(esc,r))+r' \\' for r in [heads,*rows]]
    lines += [r'\hline',r'\end{tabular}']
    (out/'tables'/f'{name}.tex').write_text('\n'.join(lines)+'\n')
for index,path in [(1,'author/table_01.csv'),(2,'wfr80/later_through_2017/table_02.csv')]:
    data=read(path)
    for panel in ('a','b'):
        prefix=f'panel_{panel}_'
        table(f'table_{index:02}_{panel}', ['Rank','Factor','Coefficient','Abs. t','Published b','Published abs. t'],
              [[r['rank'],r[prefix+'factor'],num(r[prefix+'b']),num(r[prefix+'abs_t']),'--','--'] for r in data],[path,'Requested July 2018 benchmark unavailable.'])
for panel in ('a','b'):
    table(f'table_03_{panel}', ['Rank','Factor','Coefficient','Abs. t','Published b','Published abs. t'],
          [[i,'--','--','--','--','--'] for i in range(1,12)],
          ['Exact Anomaly 1375 paper-window coefficient export and WFR3400 fit unavailable.','Do not substitute the reduced 1323 specification.'])
paths=['author/table_04.csv','wfr80/later_through_2017/table_04.csv']
rows=[]
for label,path in zip(['Anomaly 50 (bundled)','WFR80 (rebuilt)'],paths):
    r=read(path)[0]
    for k,title in [('capm','CAPM'),('ff6','FF6'),('char_sparse','Sparse raw'),('pc_sparse','Sparse PC')]:
        rows.append([label,title,num(r[k+'_alpha']),num(r[k+'_se']),'--','--'])
for title in ['CAPM','FF6','Sparse raw','Sparse PC']: rows.append(['Anomaly 1375',title,'--','--','--','--'])
table('table_04',['Dataset','Benchmark','Alpha','SE','Published alpha','Published SE'],rows,paths)
paths=['available_samples/sample_comparison.csv','wfr80/sample_comparison.csv']
table('sample_comparison',['Model','Baseline','Combined','Extension only'],
      [[r['case'],*[num(r[c],100) for c in ['paper_l2_oos_r2','combined_l2_oos_r2','new_only_l2_oos_r2']]] for path in paths for r in read(path)],paths)
for name,path,keys in [
('anomaly_matched','anomaly-fscore/matched_estimates.csv',['portfolios','basis','observations','l2_cv_r2','l1l2_max_cv_r2']),
('anomaly_pooled','anomaly-extension/combined_estimates.csv',['portfolios','basis','observations','l2_cv_r2','l1l2_max_cv_r2']),
('anomaly_long','anomaly-long/estimates.csv',['dataset','period','basis','observations','l2_cv_r2','l1l2_max_cv_r2'])]:
    table(name,[{'l2_cv_r2':'L2 R2 (%)','l1l2_max_cv_r2':'L1+L2 R2 (%)'}.get(k,k.title()) for k in keys],[[num(r[k],100) if k.endswith('r2') else r[k] for k in keys] for r in read(path)],[path])
paths=['available_samples/post2017_frozen/new_only_oos_r2.csv','wfr80/post2017_frozen/new_only_oos_r2.csv','anomaly-extension/new_only_oos_r2.csv','anomaly-long/new_only_oos_r2.csv']
table('frozen_extension',['Sample / dataset','Basis','Train N','Test N','OOS R2 (%)'],[[label+' / '+r['dataset'],r['model'],r['train_observations'],r['test_observations'],num(r['new_only_oos_r2'],100)] for label,path in zip(['FF25','WFR','Matched','Long'],paths) for r in read(path)],paths)
for area in ['author','available_samples/paper','available_samples/combined','available_samples/new_only','wfr80/later_through_2017','wfr80/combined','wfr80/new_only']:
    for f in (src/area).glob('figure_*.pdf'):
        shutil.copyfile(f,out/'figures'/(area.replace('/','_')+'_'+f.name))
titles={'table_01_a':'Table 1a. Bundled Anomaly 50 (raw)', 'table_01_b':'Table 1b. Bundled Anomaly 50 (PC)','table_02_a':'Table 2a. Rebuilt WFR80 (raw, 1971--2017)','table_02_b':'Table 2b. Rebuilt WFR80 (PC, 1971--2017)','table_03_a':'Table 3a. Anomaly 1375','table_03_b':'Table 3b. WFR3400','table_04':'Table 4. Training through 2004, test 2005--2017','sample_comparison':'L2 cross-validation R-squared (percent)','anomaly_matched':'Matched anomaly results, July 1988--2017','anomaly_pooled':'Matched pooled anomaly results, July 1988--2025','anomaly_long':'Long samples excluding F-score','frozen_extension':'Frozen post-2017 evaluations'}
doc=[r'\documentclass{article}',r'\begin{document}']
for k,title in titles.items():
    doc += [r'\noindent\textbf{'+title+'}'+r'\par\medskip',r'\noindent\input{tables/'+k+r'.tex}\par\bigskip',r'\clearpage']
doc += [r'\end{document}']
(out/'tables-preview.tex').write_text('\n'.join(doc)+'\n')
