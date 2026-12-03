function signals = scs_compute_daily_signals( ...
        dailyPath, factorPath, indexPath, workRoot, cacheVersion)
%SCS_COMPUTE_DAILY_SIGNALS Build IVOL and beta from streamed daily moments.
%
% Daily rows are reduced to PERMNO-month sufficient statistics in one pass.
% IVOL uses the prior three calendar months of FF3 residuals. Beta uses up
% to 60 prior months of daily returns against the CRSP equal-weighted index
% and requires at least 36 represented calendar months.

    if ~isfolder(workRoot)
        mkdir(workRoot);
    end
    chunkRoot = fullfile(workRoot, 'daily_chunks');
    if ~isfolder(chunkRoot)
        mkdir(chunkRoot);
    end
    cachePath = fullfile(workRoot, 'daily_sufficient_statistics.mat');
    signature = scs_cache_key({dailyPath, factorPath, indexPath}, ...
        struct('stage', 'daily_signals', 'cache_version', cacheVersion));
    existingChunks = dir(fullfile(chunkRoot, '*_chunk_*.mat'));
    if isfile(cachePath) && ~isempty(existingChunks)
        cached = load(cachePath, 'signals', 'signature');
        if isfield(cached, 'signals') && isfield(cached, 'signature') ...
                && isequal(cached.signature, signature)
            signals = cached.signals;
            return
        end
    end
    for oldChunk = reshape(existingChunks, 1, [])
        delete(fullfile(oldChunk.folder, oldChunk.name));
    end
    factors = scs_read_ken_french_table(factorPath, 'daily', ...
        {'Mkt-RF', 'SMB', 'HML', 'RF'});
    factors.mkt = factors.mkt_rf / 100;
    factors.smb = factors.smb / 100;
    factors.hml = factors.hml / 100;
    factors.rf = factors.rf / 100;
    factors = factors(:, {'date', 'mkt', 'smb', 'hml', 'rf'});

    indexes = scs_read_table(indexPath, {'dlycaldt', 'ewretd'});
    indexes.date = scs_parse_date(indexes.dlycaldt, 'dlycaldt');
    indexes.ew = double(indexes.ewretd) - lookup_rf(indexes.date, factors);
    indexes = indexes(:, {'date', 'ew'});

    try
        store = tabularTextDatastore(dailyPath, ...
            'SelectedVariableNames', {'PERMNO', 'DlyCalDt', 'DlyRet'}, ...
            'ReadSize', 1000000);
    catch exception
        error('SCS:DailyDatastoreFailure', ...
            ['Unable to stream %s. If this MATLAB release cannot stream ' ...
             'CSV.GZ, decompress it once and update the input path.\n%s'], ...
            dailyPath, exception.message);
    end

    accumulated = table();
    chunkNumber = 0;
    duplicateCount = 0;
    previous = table();
    while hasdata(store)
        chunk = read(store);
        chunkNumber = chunkNumber + 1;
        if isempty(chunk)
            continue
        end
        names = matlab.lang.makeValidName(lower(chunk.Properties.VariableNames), ...
            'ReplacementStyle', 'underscore');
        chunk.Properties.VariableNames = names;
        chunk.date = scs_parse_date(chunk.dlycaldt, 'DlyCalDt');
        chunk = chunk(:, {'permno', 'date', 'dlyret'});
        [chunk, previous, removed] = collapse_repeated_dates(chunk, previous, dailyPath);
        duplicateCount = duplicateCount + removed;
        [foundFactor, factorRow] = ismember(chunk.date, factors.date);
        [foundIndex, indexRow] = ismember(chunk.date, indexes.date);
        good = foundFactor & foundIndex & isfinite(chunk.dlyret) ...
            & chunk.dlyret >= -1;
        chunk = chunk(good, :);
        factorRow = factorRow(good);
        indexRow = indexRow(good);
        if isempty(chunk)
            continue
        end
        % FF3 regressions use security excess returns. Monthly buy-and-hold
        % portfolios must drift using raw security returns.
        rawReturn = double(chunk.dlyret);
        y = rawReturn - factors.rf(factorRow);
        m = factors.mkt(factorRow);
        s = factors.smb(factorRow);
        h = factors.hml(factorRow);
        z = indexes.ew(indexRow);
        monthValue = dateshift(chunk.date, 'end', 'month');
        write_daily_chunks(chunkRoot, chunkNumber, double(chunk.permno), ...
            chunk.date, rawReturn, monthValue);
        [group, permno, monthValue] = findgroups(double(chunk.permno), monthValue);
        n = splitapply(@numel, y, group);
        statistics = table(permno, monthValue, n, ...
            splitapply(@sum, y, group), ...
            splitapply(@sum, y .^ 2, group), ...
            splitapply(@sum, m, group), ...
            splitapply(@sum, s, group), ...
            splitapply(@sum, h, group), ...
            splitapply(@sum, m .^ 2, group), ...
            splitapply(@sum, s .^ 2, group), ...
            splitapply(@sum, h .^ 2, group), ...
            splitapply(@sum, m .* s, group), ...
            splitapply(@sum, m .* h, group), ...
            splitapply(@sum, s .* h, group), ...
            splitapply(@sum, y .* m, group), ...
            splitapply(@sum, y .* s, group), ...
            splitapply(@sum, y .* h, group), ...
            splitapply(@sum, z, group), ...
            splitapply(@sum, z .^ 2, group), ...
            splitapply(@sum, y .* z, group), ...
            'VariableNames', statistic_names());
        accumulated = [accumulated; statistics]; %#ok<AGROW>
        if mod(chunkNumber, 20) == 0
            accumulated = consolidate(accumulated);
        end
    end
    fprintf('CRSP daily: collapsed %d matching repeated rows across %d batches.\n', ...
        duplicateCount, chunkNumber);
    accumulated = consolidate(accumulated);
    disp('Computing rolling daily signals from consolidated monthly statistics.');
    signals = rolling_signals(accumulated);
    save(cachePath, 'accumulated', 'signals', 'signature', '-v7.3');
end


function [chunk, previous, removed] = collapse_repeated_dates(chunk, previous, path)
    hasPrevious = ~isempty(previous);
    if hasPrevious
        chunk = [previous; chunk];
    end
    previous = chunk(end, :);
    current = (2:height(chunk))';
    before = current - 1;
    sameSecurity = chunk.permno(current) == chunk.permno(before);
    descending = chunk.permno(current) < chunk.permno(before) ...
        | (sameSecurity & chunk.date(current) < chunk.date(before));
    assert(~any(descending), 'SCS:UnsortedCRSPDaily', ...
        'Expected %s to be ordered by PERMNO and DlyCalDt.', path);
    repeated = current(sameSecurity & chunk.date(current) == chunk.date(before));
    value = chunk.dlyret(repeated);
    prior = chunk.dlyret(repeated - 1);
    conflict = find(~(value == prior | (isnan(value) & isnan(prior))), 1);
    if ~isempty(conflict)
        row = repeated(conflict);
        error('SCS:ConflictingCRSPDaily', ...
            'Conflicting returns for PERMNO %d on %s in %s.', ...
            chunk.permno(row), char(string(chunk.date(row), 'yyyy-MM-dd')), path);
    end
    removed = numel(repeated);
    chunk(repeated, :) = [];
    if hasPrevious
        chunk(1, :) = [];
    end
end


function write_daily_chunks(root, chunkNumber, permno, date, ret, monthValue)
    [sortedMonths, order] = sort(monthValue);
    first = find([true; sortedMonths(2:end) ~= sortedMonths(1:end-1)]);
    last = [first(2:end) - 1; numel(sortedMonths)];
    for i = 1:numel(first)
        selected = order(first(i):last(i));
        monthKey = datestr(sortedMonths(first(i)), 'yyyymm');
        path = fullfile(root, sprintf('%s_chunk_%05d.mat', ...
            monthKey, chunkNumber));
        daily = table(permno(selected), date(selected), ret(selected), ...
            'VariableNames', {'permno', 'date', 'ret'}); %#ok<NASGU>
        save(path, 'daily');
    end
end


function names = statistic_names()
    names = {'permno', 'month', 'n', 'sy', 'sy2', 'sm', 'ss', 'sh', ...
        'sm2', 'ss2', 'sh2', 'sms', 'smh', 'ssh', 'sym', 'sys', ...
        'syh', 'sz', 'sz2', 'syz'};
end


function reduced = consolidate(data)
    if isempty(data)
        reduced = data;
        return
    end
    data = sortrows(data, {'permno', 'month'});
    [group, permno, monthValue] = findgroups(data.permno, data.month);
    values = data{:, 3:end};
    reducedValues = splitapply(@(x) sum(x, 1), values, group);
    allNames = statistic_names();
    reduced = array2table(reducedValues, ...
        'VariableNames', allNames(3:end));
    reduced = addvars(reduced, permno, monthValue, 'Before', 1, ...
        'NewVariableNames', {'permno', 'month'});
end


function signals = rolling_signals(statistics)
    statistics = sortrows(statistics, {'permno', 'month'});
    signals = statistics(:, {'permno', 'month'});
    signals.ivol = nan(height(statistics), 1);
    signals.betaarb = nan(height(statistics), 1);
    monthKey = 12 * year(statistics.month) + month(statistics.month);
    values = statistics{:, 3:end};
    [~, first] = unique(statistics.permno, 'stable');
    first = [first; height(statistics) + 1];
    for company = 1:(numel(first) - 1)
        rows = first(company):(first(company + 1) - 1);
        localMonths = monthKey(rows);
        localValues = values(rows, :);
        for t = 1:numel(rows)
            formation = localMonths(t);
            earlier = localMonths < formation;
            ivolWindow = localMonths >= formation - 3 & earlier;
            if sum(ivolWindow) == 3
                sufficient = sum(localValues(ivolWindow, :), 1);
                signals.ivol(rows(t)) = residual_volatility(sufficient);
            end

            betaWindow = localMonths >= formation - 60 & earlier;
            represented = sum(betaWindow);
            if represented >= 36
                sufficient = sum(localValues(betaWindow, :), 1);
                signals.betaarb(rows(t)) = market_beta(sufficient);
            end
        end
    end
end


function value = residual_volatility(v)
    n = v(1); sy = v(2); sy2 = v(3);
    xtx = [n, v(4), v(5), v(6); ...
        v(4), v(7), v(10), v(11); ...
        v(5), v(10), v(8), v(12); ...
        v(6), v(11), v(12), v(9)];
    xty = [sy; v(13); v(14); v(15)];
    if n <= 4 || rcond(xtx) < 1e-12
        value = nan;
        return
    end
    coefficient = xtx \ xty;
    rss = max(0, sy2 - coefficient' * xty);
    value = sqrt(rss / (n - 4));
end


function value = market_beta(v)
    n = v(1); sy = v(2);
    xtx = [n, v(16); v(16), v(17)];
    xty = [sy; v(18)];
    if n <= 2 || rcond(xtx) < 1e-12
        value = nan;
        return
    end
    coefficient = xtx \ xty;
    value = coefficient(2);
end


function rf = lookup_rf(dates, factors)
    [found, row] = ismember(dates, factors.date);
    assert(all(found), 'SCS:MissingRiskFreeDate', ...
        'Daily CRSP index includes dates absent from the FF factor file.');
    rf = factors.rf(row);
end
