function scs_write_adjusted_variants(out,gaps,absent,root,cfg)
% Write the adjusted-sample CSVs (root/anomaly and root/wfr_after_1970) plus
% coverage.csv, date_exclusions.csv and preparation_manifest.json.
% Days with an incomplete portfolio return are dropped and listed. WFR starts
% in the month of its first complete day on or after 1 Jan 1971.
ids = {'anomaly50','anomaly1375','wfr80','wfr3400'};
wfrIds = [cfg.wfr_ratio_ids,cfg.wfr_return_ids];
names = {strcat('r_',cfg.anomaly_ids),out.anomaly_names,strcat('r_',wfrIds),out.wfr_names};
paperEnd = datetime(cfg.paper_end);
excluded = table();
coverage = table();
manifest = struct('status','preparing','date_exclusions_file','date_exclusions.csv','coverage_file','coverage.csv','wfr_cutoff','1971-01-01', ...
    'holding_rule','missing return of a held stock: holdings unchanged, day dropped');
for i = 1:numel(ids)
    id = ids{i};
    values = out.(id);
    valid = all(isfinite(values),2) & isfinite(out.rme) & isfinite(out.re_ew);
    isWfr = startsWith(id,'wfr');
    start = datetime(cfg.samples.(id).paper_start);
    if isWfr
        first = find(out.date >= datetime(1971,1,1) & valid,1);
        assert(~isempty(first),'no complete returns after 1970 for %s',id);
        start = dateshift(out.date(first),'start','month');
    end
    folder = fullfile(root,'anomaly');
    familyGaps = gaps.anomaly;
    if isWfr
        folder = fullfile(root,'wfr_after_1970');
        familyGaps = gaps.wfr;
    end
    if ~isfolder(folder), mkdir(folder); end
    dates = out.date;
    inRange = dates >= start;
    reasons = repmat("Undefined portfolio return or market input",numel(dates),1);
    [held,loc] = ismember(dates,familyGaps.date);
    reasons(held) = "Missing return for a held stock";
    stocks = strings(numel(dates),1);
    stocks(held) = familyGaps.missing_permnos(loc(held));
    omit = ~valid & (inRange | ~isWfr);
    excludedDates = [dates(omit); absent(absent>=start)];
    excludedReasons = [reasons(omit); repmat("Trading date absent from stock returns",nnz(absent>=start),1)];
    excludedStocks = [stocks(omit); strings(nnz(absent>=start),1)];
    records = table(string(excludedDates,'yyyy-MM-dd'),repmat(string(id),numel(excludedDates),1), ...
        excludedStocks,excludedReasons,'VariableNames',{'date','affected_series','missing_permnos','reason'});
    excluded = [excluded;records];
    variants = {'paper','combined','frozen_extended'};
    if isWfr, variants{1} = 'later_through_2017'; end
    for v=1:3
        cutoff = max(dates(valid));
        if v==1 || v==3, scaleEnd=paperEnd; else, scaleEnd=cutoff; end
        if v==1, cutoff=paperEnd; end
        keep = inRange & dates<=cutoff & valid;
        scale = valid & dates<=scaleEnd;
        if isWfr, scale=scale & inRange; end
        assert(any(keep),'no observations for %s %s',id,variants{v});
        volatility = std(values(scale,:),0,1);
        assert(all(volatility>0 & isfinite(volatility)));
        n = numel(names{i});
        columns = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName(names{i}));
        prepared = array2table([out.rme(keep),out.re_ew(keep), ...
            values(keep,:).*(std(out.rme(scale))./volatility)],'VariableNames',[{'rme','re_ew'},columns]);
        prepared = addvars(prepared,string(dates(keep),'MM/dd/yyyy'),'Before',1,'NewVariableNames','date');
        writetable(prepared,fullfile(folder,['managed_portfolios_' id '_d_' variants{v} '.csv']));
        coverage = [coverage; table(string(id),string(variants{v}),n,nnz(keep), ...
            string(min(dates(keep)),'yyyy-MM-dd'),string(max(dates(keep)),'yyyy-MM-dd'), ...
            nnz(excludedDates>=start & excludedDates<=cutoff), ...
            'VariableNames',{'dataset','variant','factor_count','observations','first_date','last_date','excluded_dates'})];
        writetable(coverage,fullfile(root,'coverage.csv'));
    end
    manifest.samples.(id) = struct('start_month',char(string(start,'yyyy-MM')), ...
        'excluded_date_count',numel(excludedDates));
    writetable(sortrows(excluded,{'affected_series','date'}),fullfile(root,'date_exclusions.csv'));
    if i==numel(ids), manifest.status='prepared'; end
    scs_write_json(fullfile(root,'preparation_manifest.json'),manifest);
    fprintf('adjusted samples: %s\n',id);
end
end
