function build_anomaly_extension(dropFscore)
% Daily anomaly returns (50, or 49 without fscore, plus nonlinear terms) for
% Jul 1988 - Dec 2025, keeping days where no leg misses > 5% of its weight.
% Needs work/wfr-observed/ and monthly_signal_panel.mat; writes outputs/anomaly-extension/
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
calendar=sortrows(idx(idx.date>=datetime(1988,7,1) & idx.date<=datetime(2025,12,31),{'date'}));
[~,pos]=ismember(calendar.date,idx.date);
calendar.market_ok=marketOk(pos);
calendar.month=dateshift(calendar.date,'end','month');
root=fullfile(base,'outputs','anomaly-extension');
input=fullfile(root,'inputs');
if ~isfolder(input), mkdir(input); end
market=nan(height(calendar),2);
[~,idxRows]=ismember(calendar.date,idx.date);
good=calendar.market_ok;
rf=factors.rf(factorRow(idxRows(good)))/100;
market(good,:)=[idx.vwretd(idxRows(good))-rf,idx.ewretd(idxRows(good))-rf];
months=unique(calendar.month);
ids=cfg.anomaly_ids;
if dropFscore, ids(strcmp(ids,'fscore'))=[]; end
columns=ids;
n=numel(ids);
p=n+n*(n-1)/2+2*n;
valuesBase=nan(height(calendar),n);
valuesExpanded=nan(height(calendar),p);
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
    assert(size(holdings,2)==p);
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
    maxBase(rows,1)=max(both(:,1:n),[],2);
    maxExpanded(rows,1)=max(both,[],2);
    passBase=maxBase(rows)<=.05+1e-12;
    passExpanded=maxExpanded(rows)<=.05+1e-12;
    weighted=drift.*returns;
    longReturn=(weighted*positive)./(1-lp);
    shortReturn=(weighted*negative)./(1-sp);
    managed=longReturn-shortReturn;
    valuesBase(rows(passBase),:)=managed(passBase,1:n);
    valuesExpanded(rows(passExpanded),:)=managed(passExpanded,:);
    if mod(m,24)==0 || m==numel(months)
        fprintf('anomaly returns (%d portfolios): %d of %d months\n',p,m,numel(months));
    end
end
out=struct('dates',calendar.date,'market',market,'baseReturns',valuesBase, ...
    'expandedReturns',valuesExpanded,'baseShare',maxBase,'expandedShare',maxExpanded,'names',{names});
save(fullfile(root,sprintf('components_%d.mat',n)),'out','-v7.3');
end
