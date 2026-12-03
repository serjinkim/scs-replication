function run_no_fscore_coverage()
% Like run_weight_coverage but without fscore (anomaly49 / anomaly1323).
% Needs work/coverage-observed/ and monthly_signal_panel.mat;
% writes outputs/anomaly-no-fscore-coverage*.csv
repo='.';
base='.';
addpath(fullfile(repo,'code'));
cfg=scs_config();
source=fullfile(base,'work','coverage-observed');
assert(isfile(fullfile(source,'ready.txt')),'run extract_observed.py first');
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
calendar=sortrows(idx(idx.date>=datetime(1973,11,1) & idx.date<=datetime(2017,12,31),{'date'}));
[~,pos]=ismember(calendar.date,idx.date);
calendar.market_ok=marketOk(pos);
calendar.month=dateshift(calendar.date,'end','month');
months=unique(calendar.month);
ids=cfg.anomaly_ids;
ids(strcmp(ids,'fscore'))=[];
assert(numel(ids)==49);
stats=cell(numel(months),1);
currentYear=0;
for m=1:numel(months)
    monthEnd=months(m);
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
        [weights(:,i),d]=scs_rank_weights(stocks.(ids{i}),stocks.formation_me, ...
            true(height(stocks),1),0);
        available(:,i)=d.ranked_mask;
        valid(i)=d.valid;
    end
    [holdings,~,diag]=scs_expand_nonlinear(weights,ids,available);
    assert(size(holdings,2)==1323);
    dayKey=year(dates)*10000+month(dates)*100+day(dates);
    inMonth=floor(datenumKey/100)==currentYear*100+month(monthEnd);
    [dayMatch,dayRow]=ismember(datenumKey(inMonth),dayKey);
    [stockMatch,stockRow]=ismember(permnos(inMonth),stocks.permno);
    keep=dayMatch & stockMatch;
    values=observed(inMonth);
    returns=nan(numel(dates),height(stocks));
    returns(sub2ind(size(returns),dayRow(keep),stockRow(keep)))=values(keep);
    max50=nan(numel(dates),1); max1375=max50;
    missingStocks=zeros(numel(dates),1);
    for j=1:numel(dates)
        missing=~isfinite(returns(j,:))';
        longs=max(holdings,0);
        shorts=max(-holdings,0);
        lp=sum(longs(missing,:),1)./sum(longs,1);
        sp=sum(shorts(missing,:),1)./sum(shorts,1);
        both=max(lp,sp);
        both(isnan(lp)|isnan(sp)|~diag.valid_columns)=Inf;
        if days.market_ok(j)
            max50(j)=max(both(1:numel(ids)));
            max1375(j)=max(both);
        end
        missingStocks(j)=nnz(missing & any(holdings~=0,2));
        update=returns(j,:)';
        update(missing)=0;
        holdings=holdings.*(1+update);
    end
    stats{m}=table(string(dates,'yyyy-MM-dd'),max50,max1375,missingStocks,days.market_ok, ...
        'VariableNames',{'date','anomaly49_max_missing_leg_share','anomaly1323_max_missing_leg_share','missing_held_stocks','market_ok'});
    if mod(m,24)==0 || m==numel(months)
        fprintf('%d of %d months (%s)\n',m,numel(months),char(string(monthEnd,'yyyy-MM')));
        write_audit(vertcat(stats{1:m}),fullfile(base,'outputs'),m==numel(months));
    end
end
end

function write_audit(daily,root,complete)
    coverage=table();
    cutoffs=[0,.001,.0025,.005,.01,.02,.05];
    fields={'anomaly49_max_missing_leg_share','anomaly1323_max_missing_leg_share'};
    ids={'anomaly49','anomaly1323'};
    for k=1:2
        start="1973-11-01";
        if k==2, start="1974-02-01"; end
        rows=datetime(daily.date,'InputFormat','yyyy-MM-dd')>=datetime(start,'InputFormat','yyyy-MM-dd');
        x=daily.(fields{k})(rows);
        for t=cutoffs
            n=nnz(x<=t+1e-12);
            coverage=[coverage;table(string(ids{k}),100*t,numel(x),n, ...
                100*n/numel(x),nnz(~isfinite(x)),complete, ...
                'VariableNames',{'dataset','max_missing_weight_per_leg_percent','trading_dates','retained_dates','retention_percent','dates_with_undefined_portfolios_or_market','complete'})];
        end
    end
    writetable(daily,fullfile(root,'anomaly-no-fscore-coverage-by-date.csv'));
    writetable(coverage,fullfile(root,'anomaly-no-fscore-coverage.csv'));
end
