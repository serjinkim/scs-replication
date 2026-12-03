function diagnose_formation_coverage()
% For each day Nov 1973 - Dec 2017, list the anomaly portfolios (50 and 1375) that
% are undefined: invalid at formation or with an empty long/short leg.
% Needs work/coverage-observed/ and monthly_signal_panel.mat;
% writes work/formation-cause-detail.csv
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
    reason=strings(1,numel(ids));
    ranked=zeros(1,numel(ids));
    signalCount=zeros(1,numel(ids));
    for i=1:numel(ids)
        [weights(:,i),d]=scs_rank_weights(stocks.(ids{i}),stocks.formation_me, ...
            true(height(stocks),1),0);
        available(:,i)=d.ranked_mask;
        valid(i)=d.valid;
        reason(i)=string(d.invalid_reason);
        ranked(i)=d.ranked_count;
        signalCount(i)=nnz(isfinite(monthly.(ids{i})));
    end
    [holdings,names,diag]=scs_expand_nonlinear(weights,ids,available);
    dayKey=year(dates)*10000+month(dates)*100+day(dates);
    inMonth=floor(datenumKey/100)==currentYear*100+month(monthEnd);
    [dayMatch,dayRow]=ismember(datenumKey(inMonth),dayKey);
    [stockMatch,stockRow]=ismember(permnos(inMonth),stocks.permno);
    keep=dayMatch & stockMatch;
    values=observed(inMonth);
    returns=nan(numel(dates),height(stocks));
    returns(sub2ind(size(returns),dayRow(keep),stockRow(keep)))=values(keep);
    detail = cell(numel(dates),1);
    for j=1:numel(dates)
        hasLong=any(holdings>0,1);
        hasShort=any(holdings<0,1);
        invalid=find(~diag.valid_columns | ~hasLong | ~hasShort);
        if ~isempty(invalid)
            failure=repmat("Formation invalid",numel(invalid),1);
            failure(diag.valid_columns(invalid))="Holding leg exhausted";
            dailyNames=string(names(invalid))';
            inBase=invalid<=numel(ids);
            details=repmat("",numel(invalid),1);
            eligibleCount=nan(numel(invalid),1);
            allCount=eligibleCount;
            baseFailures=inBase & ~diag.valid_columns(invalid);
            details(baseFailures)=reason(invalid(baseFailures))';
            eligibleCount(inBase)=ranked(invalid(inBase));
            allCount(inBase)=signalCount(invalid(inBase));
            detail{j}=table(repmat(string(dates(j),'yyyy-MM-dd'),numel(invalid),1),dailyNames, ...
                inBase',failure,details,eligibleCount,allCount, ...
                'VariableNames',{'date','portfolio','base_portfolio','failure','detail','eligible_finite_stocks','all_finite_stocks'});
        end
        update=returns(j,:)';
        update(~isfinite(update))=0;
        holdings=holdings.*(1+update);
    end
    stats{m}=vertcat(detail{:});
    if mod(m,48)==0 || m==numel(months)
        fprintf('%d of %d months\n',m,numel(months));
    end
end
writetable(vertcat(stats{:}),fullfile(base,'work','formation-cause-detail.csv'));
end
