function diagnose_nonlinear_formation()
% Invalid nonlinear anomaly portfolios (squares, cubes, interactions) in three
% months, with the number of eligible stocks and distinct raw values.
% Needs monthly_signal_panel.mat; writes outputs/anomaly-nonlinear-formation-details.csv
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
months=datetime([2002;2004;2004],[1;3;6],[31;31;30]);
ids=cfg.anomaly_ids;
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
    invalid=find(~diag.valid_columns);
    detail=table();
    for j=reshape(invalid,1,[])
        name=names{j};
        if startsWith(name,'rX_')
            factors=strsplit(name(4:end),'__');
            i=find(strcmp(ids,factors{1})); k=find(strcmp(ids,factors{2}));
            mask=available(:,i)&available(:,k);
            values=weights(mask,i).*weights(mask,k);
        elseif startsWith(name,'r2_') || startsWith(name,'r3_')
            i=find(strcmp(ids,name(4:end)));
            mask=available(:,i);
            values=weights(mask,i).^str2double(name(2));
        else
            continue
        end
        n=nnz(mask);
        u=numel(unique(values));
        detail=[detail;table(string(monthEnd,'yyyy-MM'),string(name),n,u, ...
          'VariableNames',{'formation_month','portfolio','joint_eligible_stocks','distinct_raw_values'})];
    end
    stats{m}=detail;
end
writetable(vertcat(stats{:}),fullfile(base,'outputs','anomaly-nonlinear-formation-details.csv'));
end
