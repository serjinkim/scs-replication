function finish_anomaly_extension()
% Post-2017 coverage for the anomaly extension and the frozen OOS R2 on dates
% where both anomaly50 and anomaly49 pass. Needs components_50/49.mat
% (build_anomaly_extension) and outputs/anomaly-fscore/matched_dates.csv
base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
root=fullfile(base,'outputs','anomaly-extension');
repo='.';
addpath(fullfile(repo,'code'));
cfg=scs_config();
raw=fullfile(repo,'data','raw');
a=load(fullfile(root,'components_50.mat'),'out'); a=a.out;
b=load(fullfile(root,'components_49.mat'),'out'); b=b.out;
assert(isequal(a.dates,b.dates) && isequaln(a.market,b.market));
dates=a.dates;
train=dates<datetime(2018,1,1);
marketOK=all(isfinite(a.market),2);
d=table(string(dates,'yyyy-MM-dd'),marketOK,a.baseShare,b.baseShare,a.expandedShare,b.expandedShare, ...
    'VariableNames',{'date','market_ok','anomaly50','anomaly49','anomaly1375','anomaly1323'});
d.matched_50=marketOK & d.anomaly50<=.05+1e-12 & d.anomaly49<=.05+1e-12;
d.matched_1375=marketOK & d.anomaly1375<=.05+1e-12 & d.anomaly1323<=.05+1e-12;
old=readtable(fullfile(base,'outputs','anomaly-fscore','matched_dates.csv'),'TextType','string','DatetimeType','text');
% pre-2018 dates must match the earlier matched run
assert(isequal(d.date(train),old.date));
assert(isequal(d.matched_50(train),logical(old.match_50_49)) && isequal(d.matched_1375(train),logical(old.match_1375_1323)));
writetable(d,fullfile(root,'coverage_by_date.csv'));
coverage=table();
for id=["anomaly50","anomaly49","anomaly1375","anomaly1323","matched_50","matched_1375"]
    for yr=[0,2018:2025]
        period=~train & (yr==0 | year(dates)==yr);
        if startsWith(id,"matched"), pass=d.(id); else, pass=d.(id)<=.05+1e-12; end
        coverage=[coverage;table(id,yr,nnz(period),nnz(period & pass),100*nnz(period & pass)/nnz(period), ...
            'VariableNames',{'dataset','year_0_all','trading_dates','retained_dates','coverage_percent'})];
    end
end
writetable(coverage,fullfile(root,'coverage.csv'));
fprintf('extension coverage written\n');
keep=d.matched_50;
for n=[50,49]
    if n==50, data=a; else, data=b; end
    id=sprintf('anomaly%d',n);
    t=array2table([data.market(keep,:),data.baseReturns(keep,:)], ...
        'VariableNames',[{'rme','re_ew'},cellstr(string(data.names(1:n)))]);
    t=addvars(t,string(dates(keep),'MM/dd/yyyy'),'Before',1,'NewVariableNames','date');
    path=fullfile(root,[id '_frozen_input.csv']);
    writetable(t,path);
    cases(51-n)=struct('id',id,'path',path,'kfold',cfg.samples.anomaly50.kfold, ...
        'factor_count',n,'paper_start','1988-07-01','paper_end','','cache_version',cfg.cache_version);
end
scs_evaluate_frozen_r2(repo,cases,scs_find_input(raw,cfg.file_names.ff5_daily), ...
    scs_find_input(raw,cfg.file_names.momentum_daily),'2017-12-31',root);
end
