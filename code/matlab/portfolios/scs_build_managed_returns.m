function outputs = scs_build_managed_returns(panel, chunkRoot, indexPath, ...
        factorPath, outputRoot, config, anomalyConfig, wfrConfig)
%SCS_BUILD_MANAGED_RETURNS Create all four missing managed-return panels.

    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    anomalyIds = cellfun(@char, {anomalyConfig.signals.id}, ...
        'UniformOutput', false);
    wfrIds = [cellstr(string(wfrConfig.ratio_characteristics)); ...
        cellstr(string(wfrConfig.return_characteristics))];
    anomalyColumns = anomalyIds;
    wfrColumns = strcat('wfr_', [ ...
        cellstr(string(wfrConfig.ratio_characteristics)); ...
        cellstr(string(wfrConfig.return_characteristics))]);

    indexReturns = prepare_index_returns(indexPath, factorPath);
    monthsToRun = unique(panel.month);
    outputs = struct();
    outputs.dates = cell(numel(monthsToRun), 1);
    outputs.anomaly1375 = cell(numel(monthsToRun), 1);
    outputs.wfr3400 = cell(numel(monthsToRun), 1);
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

        anomalyBase = build_weights(formation, anomalyColumns, ...
            config.minimum_market_cap_share);
        [anomalyExpanded, anomalyNames] = scs_expand_nonlinear( ...
            anomalyBase, anomalyIds);
        wfrBase = build_weights(formation, wfrColumns, ...
            config.minimum_market_cap_share);
        [wfrExpanded, wfrNames] = scs_expand_nonlinear(wfrBase, wfrIds);

        outputs.dates{monthIndex} = dates;
        outputs.anomaly1375{monthIndex} = scs_buy_and_hold_matrix( ...
            anomalyExpanded, returnMatrix);
        outputs.wfr3400{monthIndex} = scs_buy_and_hold_matrix( ...
            wfrExpanded, returnMatrix);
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
    outputs.rme = indexReturns.rme(rows);
    outputs.re_ew = indexReturns.re_ew(rows);

    write_variants(outputs, outputRoot, config, anomalyIds, wfrIds);
end


function weights = build_weights(formation, columns, minimumMarketShare)
    columns = cellstr(string(columns));
    weights = zeros(height(formation), numel(columns));
    for i = 1:numel(columns)
        weights(:, i) = scs_rank_weights(double(formation.(columns{i})), ...
            formation.formation_me, formation.eligible, minimumMarketShare);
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


function write_variants(outputs, outputRoot, config, anomalyIds, wfrIds)
    datasets = { ...
        'anomaly50', outputs.anomaly50, strcat('r_', anomalyIds); ...
        'wfr80', outputs.wfr80, strcat('r_', wfrIds); ...
        'anomaly1375', outputs.anomaly1375, outputs.anomaly_names; ...
        'wfr3400', outputs.wfr3400, outputs.wfr_names};
    paperEnd = datetime(config.paper_end, 'InputFormat', 'yyyy-MM-dd');
    for i = 1:size(datasets, 1)
        id = datasets{i, 1};
        returns = datasets{i, 2};
        names = datasets{i, 3};
        sample = config.scratch_samples.(id);
        startDate = datetime(sample.paper_start, 'InputFormat', 'yyyy-MM-dd');
        eligible = outputs.date >= startDate;
        paper = eligible & outputs.date <= paperEnd;
        assert(any(paper), 'SCS:EmptyPaperSample', ...
            'No complete dates are available for %s in the paper sample.', id);
        paperVolatility = std(returns(paper, :), 0, 1);
        assert(all(isfinite(paperVolatility) & paperVolatility > 0), ...
            'SCS:InvalidPaperPortfolioVolatility', ...
            '%s contains a constant or nonfinite paper-sample portfolio.', id);
        paperScale = std(outputs.rme(paper), 0) ./ paperVolatility;
        frozen = returns .* paperScale;
        write_managed_csv(fullfile(outputRoot, ...
            ['managed_portfolios_' id '_d_paper.csv']), ...
            outputs.date(paper), outputs.rme(paper), outputs.re_ew(paper), ...
            frozen(paper, :), names);
        write_managed_csv(fullfile(outputRoot, ...
            ['managed_portfolios_' id '_d_frozen_extended.csv']), ...
            outputs.date(eligible), outputs.rme(eligible), ...
            outputs.re_ew(eligible), frozen(eligible, :), names);

        combinedVolatility = std(returns(eligible, :), 0, 1);
        assert(all(isfinite(combinedVolatility) & combinedVolatility > 0), ...
            'SCS:InvalidCombinedPortfolioVolatility', ...
            '%s contains a constant or nonfinite combined-sample portfolio.', id);
        combinedScale = std(outputs.rme(eligible), 0) ...
            ./ combinedVolatility;
        combined = returns .* combinedScale;
        write_managed_csv(fullfile(outputRoot, ...
            ['managed_portfolios_' id '_d_combined.csv']), ...
            outputs.date(eligible), outputs.rme(eligible), ...
            outputs.re_ew(eligible), combined(eligible, :), names);
    end
end


function write_managed_csv(path, dates, rme, reEw, returns, names)
    valid = all(isfinite(returns), 2) & isfinite(rme) & isfinite(reEw);
    dates = dates(valid);
    rme = rme(valid);
    reEw = reEw(valid);
    returns = returns(valid, :);
    assert(~isempty(dates), 'SCS:NoCompleteManagedReturns', ...
        'No complete rows remain for %s.', path);
    names = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName( ...
        cellstr(string(names)), 'ReplacementStyle', 'underscore'));
    data = array2table([rme, reEw, returns], ...
        'VariableNames', [{'rme', 're_ew'}, names]);
    data = addvars(data, string(dates, 'MM/dd/yyyy'), 'Before', 1, ...
        'NewVariableNames', 'date');
    writetable(data, path);
end
