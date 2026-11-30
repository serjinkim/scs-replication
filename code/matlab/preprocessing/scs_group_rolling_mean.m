function result = scs_group_rolling_mean( ...
        values, groups, lags, timeKeys, minimumCount)
%SCS_GROUP_ROLLING_MEAN Mean over explicitly listed monthly lags.

    values = values(:);
    groups = groups(:);
    lags = reshape(lags, 1, []);
    result = nan(size(values));
    maximumLag = max(lags);
    useKeys = nargin >= 4 && ~isempty(timeKeys);
    if nargin < 5 || isempty(minimumCount)
        minimumCount = 1;
    end
    assert(minimumCount >= 1 && minimumCount <= numel(lags), ...
        'SCS:InvalidRollingMinimum', ...
        'minimumCount must be between one and the number of lags.');
    if useKeys
        timeKeys = double(timeKeys(:));
        assert(numel(timeKeys) == numel(values), ...
            'SCS:RollingTimeSizeMismatch', ...
            'Time keys and values must have equal length.');
    end
    [~, first] = unique(groups, 'stable');
    first = [first; numel(groups) + 1];
    for i = 1:(numel(first) - 1)
        rows = first(i):(first(i + 1) - 1);
        local = values(rows);
        if useKeys
            localKeys = timeKeys(rows);
            assert(numel(unique(localKeys)) == numel(localKeys), ...
                'SCS:DuplicateGroupTimeKey', ...
                'A group contains duplicate time keys.');
            window = nan(numel(rows), numel(lags));
            for lagIndex = 1:numel(lags)
                [found, source] = ismember( ...
                    localKeys - lags(lagIndex), localKeys);
                window(found, lagIndex) = local(source(found));
            end
            sufficient = sum(isfinite(window), 2) >= minimumCount;
            result(rows(sufficient)) = mean(window(sufficient, :), 2, ...
                'omitnan');
        else
            for t = (maximumLag + 1):numel(rows)
                window = local(t - lags);
                if sum(isfinite(window)) >= minimumCount
                    result(rows(t)) = mean(window, 'omitnan');
                end
            end
        end
    end
end
