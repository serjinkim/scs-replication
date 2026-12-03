function run_wfr_weight_raw()
% Redo run_wfr_weight_fast from 1984 on with returns from work/wfr-observed/, check it
% matches outputs/wfr-fast-coverage-by-date.csv and keep the fast rows before 1984.
% Writes outputs/wfr-raw-coverage*.csv (read by build_wfr5_returns)
repo='.';
base='.';
addpath(fullfile(repo,'code'));
cfg=scs_config();
source=fullfile(base,'work','wfr-observed');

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
fastRun=readtable(fullfile(base,'outputs','wfr-fast-coverage-by-date.csv'),'TextType','string','DatetimeType','text');
fastRun.market_ok=logical(fastRun.market_ok);
reference=fastRun(fastRun.date>="1984-01-01",:);
prefix=fastRun(fastRun.date<"1984-01-01",:);
assert(~isempty(reference) && height(prefix)>0);
months=unique(calendar.month(calendar.date>=datetime(1984,1,1)));
ids=[cfg.wfr_ratio_ids,cfg.wfr_return_ids]; columns=strcat('wfr_',ids); assert(numel(ids)==80);
stats=cell(numel(months),1);
currentYear=0;
for m=1:numel(months)
    monthEnd=months(m);
    yearFile=fullfile(source,sprintf('%d.bin',year(monthEnd)));
    assert(isfile(fullfile(source,'ready.txt')) && isfile(yearFile));
    days=calendar(calendar.month==monthEnd,:);
    dates=days.date;
    if year(monthEnd)~=currentYear
        currentYear=year(monthEnd);
        f=fopen(fullfile(source,sprintf('%d.bin',currentYear)),'r','ieee-le');
        assert(f~=-1);
        raw=fread(f,[4,Inf],'int32=>int32'); fclose(f);
        permnos=double(raw(1,:))';
        datenumKey=double(raw(2,:))';
        observed=typecast(reshape(raw(3:4,:),[],1),'double');
        clear raw
    end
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
    dayKey=year(dates)*10000+month(dates)*100+day(dates);
    inMonth=floor(datenumKey/100)==currentYear*100+month(monthEnd);
    [dayMatch,dayRow]=ismember(datenumKey(inMonth),dayKey);
    [stockMatch,stockRow]=ismember(permnos(inMonth),stocks.permno);
    keep=dayMatch & stockMatch;
    values=observed(inMonth);
    returns=nan(numel(dates),height(stocks));
    returns(sub2ind(size(returns),dayRow(keep),stockRow(keep)))=values(keep);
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
    [overlap,rows]=ismember(stats{m}.date,reference.date);
    for name=["wfr80_max_missing_leg_share","wfr3400_max_missing_leg_share"]
        new=stats{m}.(name)(overlap);
        old=reference.(name)(rows(overlap));
        assert(all((new==old) | (isnan(new)&isnan(old)) | abs(new-old)<1e-12), ...
            'raw and fast missing-weight shares differ');
    end
    % 156 = months 1971-1983 taken from the fast run
    if mod(m,12)==0 || m==numel(months)
        fprintf('%d of %d months (%s)\n',m+156,numel(months)+156,char(string(monthEnd,'yyyy-MM')));
        write_audit(vertcat(prefix,stats{1:m}),fullfile(base,'outputs'),m==numel(months));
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
    writetable(daily,fullfile(root,'wfr-raw-coverage-by-date.csv'));
    writetable(coverage,fullfile(root,'wfr-raw-coverage.csv'));
end
