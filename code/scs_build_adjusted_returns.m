function outputs = scs_build_adjusted_returns(panel, chunkRoot, indexPath, ...
        factorPath, outputRoot, config)
%SCS_BUILD_MANAGED_RETURNS Create all four missing managed-return panels.

    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    anomalyIds = config.anomaly_ids;
    wfrIds = [config.wfr_ratio_ids, config.wfr_return_ids];
    anomalyColumns = anomalyIds;
    wfrColumns = strcat('wfr_', wfrIds);

    indexReturns = prepare_index_returns(indexPath, factorPath);
    monthsToRun = unique(panel.month(panel.month >= datetime(1963,7,1)));
    outputs = struct();
    outputs.dates = cell(numel(monthsToRun), 1);
    outputs.anomaly1375 = cell(numel(monthsToRun), 1);
    outputs.wfr3400 = cell(numel(monthsToRun), 1);
    anomalyGaps = cell(size(monthsToRun));
    wfrGaps = cell(size(monthsToRun));
    anomalyNames = {};
    wfrNames = {};

    for monthIndex = 1:numel(monthsToRun)
        formationMonth = monthsToRun(monthIndex);
        chunks = dir(fullfile(chunkRoot, ...
            [datestr(formationMonth, 'yyyymm') '_chunk_*.mat']));
        if isempty(chunks)
            continue
        end
        daily = table();
        for chunk = 1:numel(chunks)
            loaded = load(fullfile(chunks(chunk).folder, chunks(chunk).name), ...
                'daily');
            daily = [daily; loaded.daily]; %#ok<AGROW>
        end
        daily = sortrows(daily, {'date', 'permno'});
        assert_unique_daily(daily);
        dates = unique(daily.date);
        formation = panel(panel.month == formationMonth, :);
        if isempty(formation)
            continue
        end
        formation = sortrows(formation, 'permno');
        [returnMatrix, formation] = align_returns(daily, dates, formation);

        [anomalyBase, anomalyBaseValid, anomalyAvailable] = build_weights( ...
            formation, anomalyColumns, ...
            config.minimum_market_cap_share);
        [anomalyExpanded, anomalyNames, anomalyDiagnostics] = scs_expand_nonlinear( ...
            anomalyBase, anomalyIds, anomalyAvailable);
        assert(isequal(anomalyDiagnostics.valid_columns(1:numel(anomalyIds)), ...
            anomalyBaseValid), ...
            'SCS:BaseValidityMismatch', ...
            'Anomaly base validity changed during nonlinear expansion.');
        [wfrBase, wfrBaseValid, wfrAvailable] = build_weights( ...
            formation, wfrColumns, ...
            config.minimum_market_cap_share);
        [wfrExpanded, wfrNames, wfrDiagnostics] = ...
            scs_expand_nonlinear(wfrBase, wfrIds, wfrAvailable);
        assert(isequal(wfrDiagnostics.valid_columns(1:numel(wfrIds)), ...
            wfrBaseValid), ...
            'SCS:BaseValidityMismatch', ...
            'WFR base validity changed during nonlinear expansion.');

        outputs.dates{monthIndex} = dates;
        [anomalyReturns,anomalyGaps{monthIndex}] = apply_observed_returns( ...
            anomalyExpanded, returnMatrix, dates, formation.permno);
        anomalyReturns(:, ~anomalyDiagnostics.valid_columns) = nan;
        outputs.anomaly1375{monthIndex} = anomalyReturns;
        [wfrReturns,wfrGaps{monthIndex}] = apply_observed_returns( ...
            wfrExpanded, returnMatrix, dates, formation.permno);
        wfrReturns(:, ~wfrDiagnostics.valid_columns) = nan;
        outputs.wfr3400{monthIndex} = wfrReturns;
        if mod(monthIndex,24)==0
            fprintf('Constructed managed returns through %s (%d of %d months).\n', ...
                char(string(formationMonth,'yyyy-MM')),monthIndex,numel(monthsToRun));
        end
    end

    keep = ~cellfun(@isempty, outputs.dates);
    outputs.date = vertcat(outputs.dates{keep});
    outputs.anomaly1375 = vertcat(outputs.anomaly1375{keep});
    outputs.wfr3400 = vertcat(outputs.wfr3400{keep});
    outputs.anomaly50 = outputs.anomaly1375(:, 1:numel(anomalyIds));
    outputs.wfr80 = outputs.wfr3400(:, 1:numel(wfrIds));
    outputs.anomaly_names = anomalyNames;
    outputs.wfr_names = wfrNames;
    [found, rows] = ismember(outputs.date, indexReturns.date);
    assert(all(found), 'SCS:MissingMarketReturn', ...
        'Managed-return dates are missing from the CRSP index series.');
    assert(all(days(diff(outputs.date)) > 0), ...
        'SCS:NonUniqueManagedDates', ...
        'Managed-return dates must be unique and increasing.');
    expectedDates = indexReturns.date(indexReturns.date >= outputs.date(1) ...
        & indexReturns.date <= outputs.date(end));
    outputs.rme = indexReturns.rme(rows);
    outputs.re_ew = indexReturns.re_ew(rows);
    gaps.anomaly = vertcat(anomalyGaps{:});
    gaps.wfr = vertcat(wfrGaps{:});
    absentDates = setdiff(expectedDates, outputs.date);
    save(fullfile(outputRoot,'adjusted_return_components.mat'),'outputs','gaps','absentDates','-v7.3');
    scs_write_adjusted_variants(outputs,gaps,absentDates,outputRoot,config);

end


function [weights, valid, available] = build_weights( ...
        formation, columns, minimumMarketShare)
    columns = cellstr(string(columns));
    weights = zeros(height(formation), numel(columns));
    valid = false(1, numel(columns));
    available = false(height(formation), numel(columns));
    for i = 1:numel(columns)
        [weights(:, i), diagnostics] = scs_rank_weights( ...
            double(formation.(columns{i})), ...
            formation.formation_me, formation.eligible, minimumMarketShare);
        valid(i) = diagnostics.valid;
        available(:, i) = diagnostics.ranked_mask;
    end
end


function [matrix, formation] = align_returns(daily, dates, formation)
    assert(numel(unique(formation.permno)) == height(formation), ...
        'SCS:DuplicateFormationStock', ...
        'Formation panel contains duplicate PERMNO-month observations.');
    stocks = formation.permno;
    [foundStock, dailyStock] = ismember(daily.permno, stocks);
    daily = daily(foundStock, :);
    dailyStock = dailyStock(foundStock);
    [~, dailyDate] = ismember(daily.date, dates);
    matrix = nan(numel(dates), numel(stocks));
    linear = sub2ind(size(matrix), dailyDate, dailyStock);
    matrix(linear) = daily.ret;
end


function assert_unique_daily(daily)
    group = findgroups(daily.date, daily.permno);
    counts = splitapply(@numel, daily.permno, group);
    assert(all(counts == 1), 'SCS:DuplicateCRSPDaily', ...
        'CRSP daily contains duplicate PERMNO-date observations.');
end


function returns = prepare_index_returns(indexPath, factorPath)
    indexes = scs_read_table(indexPath, {'dlycaldt', 'vwretd', 'ewretd'});
    indexes.date = scs_parse_date(indexes.dlycaldt, 'dlycaldt');
    factors = scs_read_ken_french_table(factorPath, 'daily', {'RF'});
    [found, rows] = ismember(indexes.date, factors.date);
    indexes = indexes(found, :);
    rows = rows(found);
    rf = factors.rf(rows) / 100;
    returns = table(indexes.date, double(indexes.vwretd) - rf, ...
        double(indexes.ewretd) - rf, ...
        'VariableNames', {'date', 'rme', 're_ew'});
end


function [out,gaps] = apply_observed_returns(weights, daily, dates, permnos)
    holdings = weights;
    out = nan(size(daily,1),size(weights,2));
    rows = cell(numel(dates),1);
    for day = 1:numel(dates)
        r = daily(day,:)';
        missing = ~isfinite(r);
        held = missing & any(holdings ~= 0,2);
        if any(held)
            rows{day} = table(dates(day),strjoin(string(permnos(held)), '|'), ...
                'VariableNames',{'date','missing_permnos'});
        end
        % Mark unavailable returns as omitted; only observed returns update holdings.
        r(missing) = 0;
        if ~any(held)
            out(day,:) = r' * holdings;
        end
        holdings = holdings .* (1+r);
    end
    gaps = vertcat(rows{:});
    if isempty(gaps)
        gaps = table(NaT(0,1),strings(0,1),'VariableNames',{'date','missing_permnos'});
    end
end
