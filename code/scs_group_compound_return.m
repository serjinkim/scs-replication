function result = scs_group_compound_return( ...
        returns, groups, firstLag, lastLag, timeKeys)
%SCS_GROUP_COMPOUND_RETURN Buy-and-hold return over monthly lags.

    returns = returns(:);
    groups = groups(:);
    assert(firstLag >= 1 && lastLag >= firstLag, 'SCS:InvalidReturnWindow', ...
        'Return lag window must satisfy 1 <= firstLag <= lastLag.');
    result = nan(size(returns));
    useKeys = nargin >= 5 && ~isempty(timeKeys);
    if useKeys
        timeKeys = double(timeKeys(:));
        assert(numel(timeKeys) == numel(returns), ...
            'SCS:CompoundTimeSizeMismatch', ...
            'Time keys and returns must have equal length.');
    end
    [~, first] = unique(groups, 'stable');
    first = [first; numel(groups) + 1];
    for i = 1:(numel(first) - 1)
        rows = first(i):(first(i + 1) - 1);
        local = returns(rows);
        if useKeys
            localKeys = timeKeys(rows);
            assert(numel(unique(localKeys)) == numel(localKeys), ...
                'SCS:DuplicateGroupTimeKey', ...
                'A group contains duplicate time keys.');
            lags = firstLag:lastLag;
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
                finite = all(isfinite(window), 2);
                targets = find(complete);
                result(rows(targets(finite))) = ...
                    prod(1 + window(finite, :), 2) - 1;
            end
        else
            for t = (lastLag + 1):numel(rows)
                window = local((t - lastLag):(t - firstLag));
                if all(isfinite(window))
                    result(rows(t)) = prod(1 + window) - 1;
                end
            end
        end
    end
end
