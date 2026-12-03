function build_wfr5_returns()
% WFR80 and WFR3400 daily returns, Jan 1971 - Dec 2025, with the 5% missing-weight screen.
% Needs work/wfr-observed/, monthly_signal_panel.mat and
% outputs/wfr-raw-coverage-by-date.csv (run_wfr_weight_raw); writes outputs/wfr5/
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
root=fullfile(base,'outputs','wfr5');
input=fullfile(root,'inputs');
if ~isfolder(input), mkdir(input); end
audit=readtable(fullfile(base,'outputs','wfr-raw-coverage-by-date.csv'),'TextType','string','DatetimeType','text');
assert(isequal(audit.date,string(calendar.date,'yyyy-MM-dd')));
market=nan(height(calendar),2);
[~,idxRows]=ismember(calendar.date,idx.date);
good=calendar.market_ok;
rf=factors.rf(factorRow(idxRows(good)))/100;
market(good,:)=[idx.vwretd(idxRows(good))-rf,idx.ewretd(idxRows(good))-rf];
months=unique(calendar.month);
values80=nan(height(calendar),80);
values3400=nan(height(calendar),3400);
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
    [holdings,names,diag]=scs_expand_nonlinear(weights,ids,available);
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
    longGross=drift*positive;
    shortGross=drift*negative;
    missingLong=missingDrift*positive;
    missingShort=missingDrift*negative;
    % share of each leg's drifted weight with no return that day
    lp=missingLong./longGross;
    sp=missingShort./shortGross;
    both=max(lp,sp);
    both(~isfinite(lp)|~isfinite(sp))=Inf;
    both(:,~diag.valid_columns)=Inf;
    both(~days.market_ok,:)=NaN;
    rows=find(calendar.month==monthEnd);
    pass80=all(both(:,1:80)<=.05+1e-12,2);
    pass3400=all(both<=.05+1e-12,2);
    assert(isequal(pass80,audit.wfr80_max_missing_leg_share(rows)<=.05+1e-12));
    assert(isequal(pass3400,audit.wfr3400_max_missing_leg_share(rows)<=.05+1e-12));
    weighted=drift.*returns;
    longReturn=(weighted*positive)./(1-lp);
    shortReturn=(weighted*negative)./(1-sp);
    managed=longReturn-shortReturn;
    values80(rows(pass80),:)=managed(pass80,1:80);
    values3400(rows(pass3400),:)=managed(pass3400,:);
    if mod(m,24)==0 || m==numel(months)
        fprintf('WFR returns: %d of %d months\n',m,numel(months));
    end
end
coverage=table();
for n=[80,3400]
    id=sprintf('wfr%d',n);
    if n==80, values=values80; else, values=values3400; end
    valid=all(isfinite(values),2);
    cutoff=calendar.date<=datetime(cfg.paper_end);
    % later_through_2017: through 2017, scaled on through-2017 vol
    % combined: all dates, scaled on all dates
    % frozen_extended: all dates, scaled on through-2017 vol
    for variant=["later_through_2017","combined","frozen_extended"]
        keep=valid;
        scale=valid;
        if variant=="later_through_2017", keep=keep & cutoff; end
        if variant~="combined", scale=scale & cutoff; end
        volatility=std(values(scale,:),0,1);
        assert(all(isfinite(volatility) & volatility>0));
        t=array2table([market(keep,:),values(keep,:).*(std(market(scale,1))./volatility)], ...
            'VariableNames',[{'rme','re_ew'},cellstr(string(names(1:n)))]);
        d=calendar.date(keep);
        t=addvars(t,string(d,'MM/dd/yyyy'),'Before',1,'NewVariableNames','date');
        writetable(t,fullfile(input,"managed_portfolios_"+id+"_d_"+variant+".csv"));
        coverage=[coverage; table(string(id),variant,nnz(keep),string(d(1),'yyyy-MM-dd'), ...
            string(d(end),'yyyy-MM-dd'),'VariableNames',{'dataset','variant','observations','first_date','last_date'})];
    end
end
writetable(coverage,fullfile(root,'coverage.csv'));
end
