function monthly = scs_add_crsp_signals(monthly, ff49Returns, dailySignals)
% Return, trading and industry signals from CRSP monthly (Appendix D).
% dailySignals (ivol, betaarb) can be empty.

    monthly = sortrows(monthly, {'permno', 'date'});
    groups = monthly.permno;
    monthKey = 12 * year(monthly.date) + month(monthly.date);
    monthly.strev = scs_group_lag(monthly.ret, groups, 1, monthKey);
    monthly.mom = scs_group_compound_return( ...
        monthly.ret, groups, 2, 7, monthKey);
    monthly.mom12 = scs_group_compound_return( ...
        monthly.ret, groups, 2, 12, monthKey);
    monthly.momrev = scs_group_compound_return( ...
        monthly.ret, groups, 14, 19, monthKey);
    monthly.lrrev = scs_group_compound_return( ...
        monthly.ret, groups, 13, 60, monthKey);
    monthly.season = scs_group_rolling_mean(monthly.ret, groups, ...
        [12, 24, 36, 48, 60], monthKey, 1);

    meLag1 = scs_group_lag(monthly.me, groups, 1, monthKey);
    meLag13 = scs_group_lag(monthly.me, groups, 13, monthKey);
    meLag60 = scs_group_lag(monthly.me, groups, 60, monthKey);
    shroutLag1 = scs_group_lag(monthly.shrout, groups, 1, monthKey);
    shroutLag13 = scs_group_lag(monthly.shrout, groups, 13, monthKey);
    monthly.formation_me = meLag1;
    monthly.formation_shrout = shroutLag1;
    monthly.nissm = shroutLag13 ./ shroutLag1;
    monthly.nissm(abs(monthly.nissm - 1) < 1e-12) = nan;
    monthly.price_signal = log(meLag1 ./ shroutLag1);
    monthly.shvol = scs_group_rolling_mean( ...
        monthly.volume, groups, 1:3, monthKey, 3) ...
        ./ shroutLag1;

    % ciss: log(ME_t-13 / ME_t-60) minus the log return over t-60..t-13
    logReturnSum = nan(height(monthly), 1);
    [~, first] = unique(groups, 'stable');
    first = [first; height(monthly) + 1];
    for i = 1:(numel(first) - 1)
        rows = first(i):(first(i + 1) - 1);
        local = monthly.ret(rows);
        localKeys = monthKey(rows);
        lags = 13:60;
        source = zeros(numel(rows), numel(lags));
        found = false(size(source));
        for lagIndex = 1:numel(lags)
            [found(:, lagIndex), source(:, lagIndex)] = ismember( ...
                localKeys - lags(lagIndex), localKeys);
        end
        complete = all(found, 2);
        if any(complete)
            indices = source(complete, :);
            window = reshape(local(indices), size(indices));
            finite = all(isfinite(window) & window > -1, 2);
            targets = find(complete);
            logReturnSum(rows(targets(finite))) = ...
                sum(log1p(window(finite, :)), 2);
        end
    end
    monthly.ciss = log(meLag13 ./ meLag60) - logReturnSum;

    firstListing = splitapply(@min, monthly.date, findgroups(monthly.permno));
    uniquePermno = unique(monthly.permno, 'stable');
    listing = table(uniquePermno, firstListing, ...
        'VariableNames', {'permno', 'first_listing'});
    monthly = innerjoin(monthly, listing, 'Keys', 'permno');
    listingMonths = 12 * (year(monthly.date) - year(monthly.first_listing)) ...
        + month(monthly.date) - month(monthly.first_listing);
    monthly.age = log(1 + listingMonths);

    industry = ff49Returns;
    industry.month = dateshift(industry.date, 'end', 'month');
    industry.date = [];
    long = stack(industry, setdiff(industry.Properties.VariableNames, ...
        {'month'}), 'NewDataVariableName', 'industry_return', ...
        'IndexVariableName', 'ff49_code');
    long.ff49_code = lower(string(long.ff49_code));
    long.industry_return = long.industry_return / 100;
    long = sortrows(long, {'ff49_code', 'month'});
    industryMonthKey = 12 * year(long.month) + month(long.month);
    long.industry_return_lag1 = scs_group_lag(long.industry_return, ...
        long.ff49_code, 1, industryMonthKey);
    long.indmom_raw = scs_group_compound_return(long.industry_return, ...
        long.ff49_code, 1, 6, industryMonthKey);
    long.indmom = scs_cross_section_rank(long.indmom_raw, long.month);
    monthly.month = dateshift(monthly.date, 'end', 'month');
    monthly = outerjoin(monthly, long(:, {'month', 'ff49_code', ...
        'industry_return_lag1', 'indmom'}), ...
        'Keys', {'month', 'ff49_code'}, 'MergeKeys', true, 'Type', 'left');
    monthly.indrrev = monthly.strev - monthly.industry_return_lag1;

    if ~isempty(dailySignals)
        dailySignals.month = dateshift(dailySignals.month, 'end', 'month');
        monthly = outerjoin(monthly, dailySignals, ...
            'Keys', {'permno', 'month'}, 'MergeKeys', true, 'Type', 'left');
    else
        monthly.ivol = nan(height(monthly), 1);
        monthly.betaarb = nan(height(monthly), 1);
    end

    nyse = false(height(monthly), 1);
    if ismember('primaryexch', monthly.Properties.VariableNames)
        exchange = upper(strtrim(string(monthly.primaryexch)));
        nyse = exchange == "N" | exchange == "NYSE";
    end
    monthly.indrrevlv = nan(height(monthly), 1);
    uniqueMonths = unique(monthly.month);
    for i = 1:numel(uniqueMonths)
        rows = monthly.month == uniqueMonths(i);
        reference = rows & nyse & isfinite(monthly.ivol);
        if any(reference)
            cutoff = median(monthly.ivol(reference));
            selected = rows & monthly.ivol < cutoff;
            monthly.indrrevlv(selected) = monthly.indrrev(selected);
        end
    end
end
