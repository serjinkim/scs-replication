function lagged = scs_group_lag(values, groups, periods, timeKeys)
%SCS_GROUP_LAG Exact-period lag within groups.
%
% timeKeys is optional for annual/quarterly/monthly panels. When supplied,
% a lag is populated only when the exact key-periods observation exists;
% this prevents a missing calendar month from being treated as month t-1.

    values = values(:);
    groups = groups(:);
    assert(numel(values) == numel(groups), 'SCS:GroupLagSizeMismatch', ...
        'Values and groups must have equal length.');
    assert(periods >= 0 && periods == floor(periods), ...
        'SCS:InvalidLag', 'Lag must be a nonnegative integer.');
    lagged = nan(size(values));
    if periods == 0
        lagged = values;
        return
    end
    useKeys = nargin >= 4 && ~isempty(timeKeys);
    if useKeys
        timeKeys = double(timeKeys(:));
        assert(numel(timeKeys) == numel(values), ...
            'SCS:GroupLagTimeSizeMismatch', ...
            'Time keys and values must have equal length.');
    end
    [~, first] = unique(groups, 'stable');
    first = [first; numel(groups) + 1];
    for i = 1:(numel(first) - 1)
        rows = first(i):(first(i + 1) - 1);
        if useKeys
            localKeys = timeKeys(rows);
            assert(numel(unique(localKeys)) == numel(localKeys), ...
                'SCS:DuplicateGroupTimeKey', ...
                'A group contains duplicate time keys.');
            [found, source] = ismember(localKeys - periods, localKeys);
            lagged(rows(found)) = values(rows(source(found)));
        elseif numel(rows) > periods
            lagged(rows((periods + 1):end)) = values(rows(1:(end - periods)));
        end
    end
end
