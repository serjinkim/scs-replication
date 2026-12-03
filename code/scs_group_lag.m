function lagged = scs_group_lag(values, groups, periods, timeKeys)
% Lag values by `periods` within each group.
% With timeKeys (year, quarter or month counter) the lag is filled only if
% the row at key - periods exists, so a gap month is not treated as t-1.

    values = values(:);
    groups = groups(:);
    assert(numel(values) == numel(groups), ...
        'values and groups differ in length');
    assert(periods >= 0 && periods == floor(periods), ...
        'lag must be a nonnegative integer');
    lagged = nan(size(values));
    if periods == 0
        lagged = values;
        return
    end
    useKeys = nargin >= 4 && ~isempty(timeKeys);
    if useKeys
        timeKeys = double(timeKeys(:));
        assert(numel(timeKeys) == numel(values), ...
            'timeKeys and values differ in length');
    end
    [~, first] = unique(groups, 'stable');
    first = [first; numel(groups) + 1];
    for i = 1:(numel(first) - 1)
        rows = first(i):(first(i + 1) - 1);
        if useKeys
            localKeys = timeKeys(rows);
            assert(numel(unique(localKeys)) == numel(localKeys), ...
                'duplicate time keys within a group');
            [found, source] = ismember(localKeys - periods, localKeys);
            lagged(rows(found)) = values(rows(source(found)));
        elseif numel(rows) > periods
            lagged(rows((periods + 1):end)) = values(rows(1:(end - periods)));
        end
    end
end
