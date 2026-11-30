function ranks = scs_cross_section_rank(values, dates)
%SCS_CROSS_SECTION_RANK Average-tie rank divided by n+1 for each date.

    values = double(values(:));
    dates = dates(:);
    ranks = nan(size(values));
    uniqueDates = unique(dates);
    for i = 1:numel(uniqueDates)
        rows = find(dates == uniqueDates(i) & isfinite(values));
        if isempty(rows)
            continue
        end
        [sorted, order] = sort(values(rows));
        localRanks = zeros(numel(rows), 1);
        first = 1;
        while first <= numel(rows)
            last = first;
            while last < numel(rows) && sorted(last + 1) == sorted(first)
                last = last + 1;
            end
            localRanks(first:last) = (first + last) / 2;
            first = last + 1;
        end
        restored = zeros(size(localRanks));
        restored(order) = localRanks;
        ranks(rows) = restored / (numel(rows) + 1);
    end
end
