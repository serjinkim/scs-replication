function ranks = scs_cross_section_rank(values, dates)
% Rank within each date, ties get the average rank, scaled by 1/(n+1).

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
