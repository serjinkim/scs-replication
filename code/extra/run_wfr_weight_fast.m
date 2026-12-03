function run_wfr_weight_fast()
% Faster version of run_wfr_weight_coverage (whole month at once via cumprod).
% Needs data/processed/scratch_work/daily_chunks/ and monthly_signal_panel.mat;
% writes outputs/wfr-fast-coverage*.csv
repo='.';
base='.';
addpath(fullfile(repo,'code'));
cfg=scs_config();
source=fullfile(repo,'data','processed','scratch_work','daily_chunks');

state=load(fullfile(repo,'data','processed','scratch_work','monthly_signal_panel.mat'),'panel');
panel=state.panel;
clear state
factorFile=scs_find_input(fullfile(repo,'data','raw'),cfg.file_names.ff3_daily);
indexFile=scs_find_input(fullfile(repo,'data','raw'),cfg.file_names.crsp_daily_indexes);
factors=scs_read_ken_french_table(factorFile,'daily',{'RF'});
idx=scs_read_table(indexFile,{'dlycaldt','vwretd','ewretd'});
idx.date=scs_parse_date(idx.dlycaldt,'DlyCalDt');
[found,factorRow]=ismember(idx.date,factors.date);
marketOk=false(height(idx),1);
marketOk(found)=isfinite(factors.rf(factorRow(found)));
marketOk=marketOk & isfinite(idx.vwretd) & isfinite(idx.ewretd);
calendar=sortrows(idx(idx.date>=datetime(1971,1,1) & idx.date<=datetime(2025,12,31),{'date'}));
[~,pos]=ismember(calendar.date,idx.date);
calendar.market_ok=marketOk(pos);
calendar.month=dateshift(calendar.date,'end','month');
months=unique(calendar.month);
ids=[cfg.wfr_ratio_ids,cfg.wfr_return_ids]; columns=strcat('wfr_',ids); assert(numel(ids)==80);
stats=cell(numel(months),1);
currentYear=0;
for m=1:numel(months)
    monthEnd=months(m);
    days=calendar(calendar.month==monthEnd,:);
    dates=days.date;
    monthly=panel(panel.month==monthEnd,:);
    equity=monthly.formation_me;
    eligible=monthly.eligible & isfinite(equity) & equity>0;
    threshold=cfg.minimum_market_cap_share*sum(equity(eligible));
    stocks=monthly(eligible & equity>=threshold,:);
    weights=zeros(height(stocks),numel(ids));
    available=false(size(weights));
    valid=false(1,numel(ids));
    for i=1:numel(ids)
        [weights(:,i),d]=scs_rank_weights(stocks.(columns{i}),stocks.formation_me, ...
            true(height(stocks),1),0);
        available(:,i)=d.ranked_mask;
        valid(i)=d.valid;
    end
    [holdings,~,diag]=scs_expand_nonlinear(weights,ids,available);
    assert(size(holdings,2)==3400);
    files=dir(fullfile(source,[char(string(monthEnd,'yyyyMM')) '_chunk_*.mat']));
    assert(~isempty(files));
    returns=nan(numel(dates),height(stocks));
    seen=false(size(returns));
    for f=1:numel(files)
        chunk=load(fullfile(files(f).folder,files(f).name),'daily');
        [dateOK,dayRow]=ismember(chunk.daily.date,dates);
        [stockOK,stockRow]=ismember(chunk.daily.permno,stocks.permno);
        keep=dateOK & stockOK;
        ind=sub2ind(size(returns),dayRow(keep),stockRow(keep));
        assert(~any(seen(ind)) && numel(unique(ind))==numel(ind));
        seen(ind)=true;
        returns(ind)=chunk.daily.ret(keep);
    end
    positive=max(holdings,0);
    negative=max(-holdings,0);
    missing=~isfinite(returns);
    returns(missing)=0;
    assert(all(returns>=-1,'all'));
    drift=[ones(1,height(stocks));cumprod(1+returns(1:end-1,:),1)];
    missingDrift=drift.*missing;
    lp=(missingDrift*positive)./(drift*positive);
    sp=(missingDrift*negative)./(drift*negative);
    both=max(lp,sp);
    both(~isfinite(lp)|~isfinite(sp))=Inf;
    both(:,~diag.valid_columns)=Inf;
    both(~days.market_ok,:)=NaN;
    max50=max(both(:,1:numel(ids)),[],2);
    max1375=max(both,[],2);
    missingStocks=sum(missing & drift~=0 & any(holdings~=0,2)',2);
        stats{m}=table(string(dates,'yyyy-MM-dd'),max50,max1375,missingStocks,days.market_ok, ...
        'VariableNames',{'date','wfr80_max_missing_leg_share','wfr3400_max_missing_leg_share','missing_held_stocks','market_ok'});
    if mod(m,24)==0 || m==numel(months)
        fprintf('%d of %d months (%s)\n',m,numel(months),char(string(monthEnd,'yyyy-MM')));
        write_audit(vertcat(stats{1:m}),fullfile(base,'outputs'),m==numel(months));
    end
end
end

function write_audit(daily,root,complete)
    sets={'wfr80','wfr3400'};
    periods={'through_2017','extension','combined'};
    date=datetime(daily.date,'InputFormat','yyyy-MM-dd');
    masks={date<datetime(2018,1,1),date>=datetime(2018,1,1),true(height(daily),1)};
    coverage=table();
    for k=1:numel(sets)
        for p=1:numel(periods)
            sample=daily(masks{p},:);
            x=sample.([sets{k} '_max_missing_leg_share']);
            for cap=[0,.05]
                row=table(string(sets{k}),string(periods{p}),cap*100,numel(x),nnz(x<=cap+1e-12), ...
                    nnz(isinf(x)),nnz(~sample.market_ok),complete, ...
                    'VariableNames',{'dataset','period','cap_percent','trading_dates','retained_dates','undefined_portfolio_dates','missing_market_dates','complete'});
                coverage=[coverage;row];
            end
        end
    end
    writetable(daily,fullfile(root,'wfr-fast-coverage-by-date.csv'));
    writetable(coverage,fullfile(root,'wfr-fast-coverage.csv'));
end
