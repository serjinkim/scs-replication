function outputs = diagnose_managed_returns(panel, chunkRoot, indexPath, ...
        factorPath, outputRoot, config, firstMonth)
% Purpose: copy of scs_build_managed_returns that walks the held positions
% day by day in the given formation month(s) and stops at the first held
% stock with no return (lists the permnos). Otherwise returns the daily
% anomaly1375 / wfr3400 returns per month. Run from the MATLAB prompt.
%
% Input parameters:
%   panel - monthly signal panel (monthly_signal_panel.mat)
%   chunkRoot - folder with the <yyyymm>_chunk_*.mat daily CRSP files
%   indexPath, factorPath - CRSP daily index file and FF3 daily file
%   outputRoot - created if missing; nothing is written to it
%   config - scs_config()
%   firstMonth - formation month(s) to check
%
% write_variants through last_complete_month are unused leftovers from the
% copied file.

    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    anomalyIds = config.anomaly_ids;
    wfrIds = [config.wfr_ratio_ids, config.wfr_return_ids];
    anomalyColumns = anomalyIds;
    wfrColumns = strcat('wfr_', wfrIds);

    indexReturns = prepare_index_returns(indexPath, factorPath);
    monthsToRun = dateshift(firstMonth, 'end', 'month');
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
            daily = [daily; loaded.daily];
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
            'anomaly base validity changed in nonlinear expansion');
        [wfrBase, wfrBaseValid, wfrAvailable] = build_weights( ...
            formation, wfrColumns, ...
            config.minimum_market_cap_share);
        [wfrExpanded, wfrNames, wfrDiagnostics] = ...
            scs_expand_nonlinear(wfrBase, wfrIds, wfrAvailable);
        assert(isequal(wfrDiagnostics.valid_columns(1:numel(wfrIds)), ...
            wfrBaseValid), ...
            'WFR base validity changed in nonlinear expansion');

        outputs.dates{monthIndex} = dates;
        anomalyReturns = diagnose_holdings( ...
            anomalyExpanded, returnMatrix, dates, formation.permno, 'anomaly');
        anomalyReturns(:, ~anomalyDiagnostics.valid_columns) = nan;
        outputs.anomaly1375{monthIndex} = anomalyReturns;
        wfrReturns = diagnose_holdings( ...
            wfrExpanded, returnMatrix, dates, formation.permno, 'wfr');
        wfrReturns(:, ~wfrDiagnostics.valid_columns) = nan;
        outputs.wfr3400{monthIndex} = wfrReturns;
    end

    fprintf('no held stock with a missing return\n');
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
        'duplicate permno-month rows in formation panel');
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
    assert(all(counts == 1), 'duplicate permno-date rows in CRSP daily');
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
        'anomaly1375', outputs.anomaly1375, outputs.anomaly_names; ...
        'wfr80', outputs.wfr80, strcat('r_', wfrIds); ...
        'wfr3400', outputs.wfr3400, outputs.wfr_names};
    paperEnd = datetime(config.paper_end, 'InputFormat', 'yyyy-MM-dd');
    firstSampleError = [];
    for i = 1:size(datasets, 1)
        id = datasets{i, 1};
        try
            write_dataset_variants(outputs, outputRoot, config, paperEnd, ...
                id, datasets{i, 2}, datasets{i, 3});
            fprintf('%s: wrote all three variants\n', id);
        catch exception
            if ~ismember(exception.identifier, {'SCS:IncompleteManagedSample', ...
                    'SCS:EmptyPaperSample', 'SCS:UnexpectedPaperStart', ...
                    'SCS:UnexpectedPaperEnd', 'SCS:NoCompleteManagedReturns'})
                rethrow(exception);
            end
            fprintf('%s sample check failed (%s): %s\n', ...
                id, exception.identifier, exception.message);
            if isempty(firstSampleError)
                firstSampleError = exception;
            end
        end
    end
    if ~isempty(firstSampleError)
        rethrow(firstSampleError);
    end
end


function write_dataset_variants(outputs, outputRoot, config, paperEnd, id, returns, names)
    sample = config.samples.(id);
    startDate = datetime(sample.paper_start, 'InputFormat', 'yyyy-MM-dd');
    eligible = outputs.date >= startDate;
    paper = eligible & outputs.date <= paperEnd;
    assert(any(paper), 'SCS:EmptyPaperSample', ...
        'no complete dates for %s in the paper sample', id);
    assert_complete_sample(outputs.date, returns, paper, id, 'paper');
    paperDates = outputs.date(paper);
    assert(dateshift(paperDates(1), 'start', 'month') == ...
        dateshift(startDate, 'start', 'month'), ...
        'SCS:UnexpectedPaperStart', ...
        '%s starts in %s, paper starts in %s', ...
        id, char(string(paperDates(1), 'yyyy-MM')), ...
        char(string(startDate, 'yyyy-MM')));
    assert(dateshift(paperDates(end), 'end', 'month') == ...
        dateshift(paperEnd, 'end', 'month'), ...
        'SCS:UnexpectedPaperEnd', ...
        '%s ends in %s, paper ends in %s', ...
        id, char(string(paperDates(end), 'yyyy-MM')), ...
        char(string(paperEnd, 'yyyy-MM')));
    % as in the author file (its means match Appendix Tables 1-2): scale each
    % portfolio to market vol using all its days through the sample end
    upToPaperEnd = outputs.date <= paperEnd;
    paperVolatility = std(returns(upToPaperEnd, :), 0, 1, 'omitnan');
    assert(all(isfinite(paperVolatility) & paperVolatility > 0), ...
        '%s: constant or nonfinite portfolio in paper sample', id);
    paperScale = std(outputs.rme(upToPaperEnd)) ./ paperVolatility;
    frozen = returns .* paperScale;
    write_managed_csv(fullfile(outputRoot, ...
        ['managed_portfolios_' id '_d_paper.csv']), ...
        outputs.date(paper), outputs.rme(paper), outputs.re_ew(paper), ...
        frozen(paper, :), names);
    extensionEnd = last_complete_month(outputs.date, returns, eligible, id);
    extended = eligible & outputs.date <= extensionEnd;
    assert_complete_sample(outputs.date, returns, extended, id, 'extended');
    write_managed_csv(fullfile(outputRoot, ...
        ['managed_portfolios_' id '_d_frozen_extended.csv']), ...
        outputs.date(extended), outputs.rme(extended), ...
        outputs.re_ew(extended), frozen(extended, :), names);

    upToExtensionEnd = outputs.date <= extensionEnd;
    combinedVolatility = std(returns(upToExtensionEnd, :), 0, 1, 'omitnan');
    assert(all(isfinite(combinedVolatility) & combinedVolatility > 0), ...
        '%s: constant or nonfinite portfolio in combined sample', id);
    combinedScale = std(outputs.rme(upToExtensionEnd)) ...
        ./ combinedVolatility;
    combined = returns .* combinedScale;
    write_managed_csv(fullfile(outputRoot, ...
        ['managed_portfolios_' id '_d_combined.csv']), ...
        outputs.date(extended), outputs.rme(extended), ...
        outputs.re_ew(extended), combined(extended, :), names);
end


function write_managed_csv(path, dates, rme, reEw, returns, names)
    assert(~isempty(dates), 'SCS:NoCompleteManagedReturns', ...
        'no complete rows left for %s', path);
    assert(all(isfinite(returns), 'all') && all(isfinite(rme)) ...
        && all(isfinite(reEw)), ...
        'nonfinite values in managed output %s', path);
    names = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName( ...
        cellstr(string(names)), 'ReplacementStyle', 'underscore'));
    data = array2table([rme, reEw, returns], ...
        'VariableNames', [{'rme', 're_ew'}, names]);
    data = addvars(data, string(dates, 'MM/dd/yyyy'), 'Before', 1, ...
        'NewVariableNames', 'date');
    writetable(data, path);
end


function assert_complete_sample(dates, returns, keep, id, label)
    invalid = keep & ~all(isfinite(returns), 2);
    if any(invalid)
        first = find(invalid, 1);
        error('SCS:IncompleteManagedSample', ...
            '%s %s sample: undefined factor on %s', ...
            id, label, char(string(dates(first), 'yyyy-MM-dd')));
    end
end


function endpoint = last_complete_month(dates, returns, eligible, id)
    months = dateshift(dates, 'end', 'month');
    candidateMonths = unique(months(eligible));
    endpoint = NaT;
    for i = 1:numel(candidateMonths)
        rows = eligible & months == candidateMonths(i);
        if ~all(all(isfinite(returns(rows, :)), 2))
            break
        end
        endpoint = max(dates(rows));
    end
    assert(~isnat(endpoint), 'SCS:NoCompleteManagedReturns', ...
        'no complete extended months for %s', id);
end


function returnsByPortfolio = diagnose_holdings(weights, dailyReturns, dates, permnos, family)
    positions = weights;
    for i = 1:size(dailyReturns, 1)
        returns = dailyReturns(i, :)';
        held = any(positions ~= 0, 2);
        missing = find(held & ~isfinite(returns));
        if ~isempty(missing)
            error('%s: %d held stocks have no return on %s, permnos: %s', ...
                family, numel(missing), char(string(dates(i), 'yyyy-MM-dd')), ...
                char(strjoin(string(permnos(missing)), ', ')));
        end
        returns(~held & ~isfinite(returns)) = 0;
        positions = positions .* (1 + returns);
    end
    returnsByPortfolio = scs_buy_and_hold_matrix(weights, dailyReturns);
end
