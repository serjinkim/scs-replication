function [weights, diagnostics] = scs_rank_weights( ...
        signal, marketEquity, universeMask, minimumMarketShare)
%SCS_RANK_WEIGHTS Construct one characteristic-managed portfolio.
%
% Applies the paper's formation-date size screen, average ranks for ties,
% rank/(n+1) scaling, demeaning, and unit-gross normalization. Stocks with
% missing signals or outside the size/universe screen receive zero weight.

    signal = signal(:);
    marketEquity = marketEquity(:);
    assert(numel(signal) == numel(marketEquity), ...
        'SCS:PortfolioInputSizeMismatch', ...
        'Signal and market equity must have the same number of rows.');

    if nargin < 3 || isempty(universeMask)
        universeMask = true(size(signal));
    else
        universeMask = logical(universeMask(:));
    end
    assert(numel(universeMask) == numel(signal), ...
        'SCS:PortfolioUniverseSizeMismatch', ...
        'Universe mask must have the same number of rows as signal.');

    if nargin < 4 || isempty(minimumMarketShare)
        minimumMarketShare = 0.0001;
    end
    assert(isscalar(minimumMarketShare) && isfinite(minimumMarketShare) ...
        && minimumMarketShare >= 0 && minimumMarketShare < 1, ...
        'SCS:InvalidMinimumMarketShare', ...
        'Minimum market share must be a finite scalar in [0,1).');

    weights = zeros(size(signal));
    validMarket = universeMask & isfinite(marketEquity) & marketEquity > 0;
    aggregateMarketEquity = sum(marketEquity(validMarket));
    assert(isfinite(aggregateMarketEquity) && aggregateMarketEquity > 0, ...
        'SCS:EmptyMarketUniverse', ...
        'Eligible universe has no positive finite market equity.');

    marketCapThreshold = minimumMarketShare * aggregateMarketEquity;
    passesSizeScreen = validMarket & marketEquity >= marketCapThreshold;
    rankedMask = passesSizeScreen & isfinite(signal);
    rankedCount = sum(rankedMask);

    diagnostics = struct();
    diagnostics.aggregate_market_equity = aggregateMarketEquity;
    diagnostics.market_cap_threshold = marketCapThreshold;
    diagnostics.universe_count = sum(universeMask);
    diagnostics.valid_market_count = sum(validMarket);
    diagnostics.excluded_small_count = sum(validMarket & ~passesSizeScreen);
    diagnostics.missing_signal_count = sum(passesSizeScreen & ~isfinite(signal));
    diagnostics.ranked_count = rankedCount;
    diagnostics.ranked_mask = rankedMask;
    diagnostics.valid = false;
    diagnostics.invalid_reason = '';

    if rankedCount < 2
        diagnostics.invalid_reason = 'fewer_than_two_ranked_stocks';
        diagnostics.net_weight = 0;
        diagnostics.gross_weight = 0;
        return
    end

    ranks = average_tie_ranks(signal(rankedMask));
    scaledRanks = ranks / (rankedCount + 1);
    centeredRanks = scaledRanks - mean(scaledRanks);
    grossUnscaled = sum(abs(centeredRanks));
    if ~(isfinite(grossUnscaled) && grossUnscaled > 0)
        diagnostics.invalid_reason = 'no_cross_sectional_variation';
        diagnostics.net_weight = 0;
        diagnostics.gross_weight = 0;
        return
    end

    weights(rankedMask) = centeredRanks / grossUnscaled;
    diagnostics.valid = true;
    diagnostics.net_weight = sum(weights);
    diagnostics.gross_weight = sum(abs(weights));

    tolerance = 100 * eps(max(1, rankedCount));
    assert(abs(diagnostics.net_weight) <= tolerance, ...
        'SCS:NonZeroNetWeight', ...
        'Managed-portfolio weights do not sum to zero.');
    assert(abs(diagnostics.gross_weight - 1) <= tolerance, ...
        'SCS:NonUnitGrossWeight', ...
        'Managed-portfolio weights do not have unit gross exposure.');
    assert(all(weights(~rankedMask) == 0), ...
        'SCS:IneligibleNonZeroWeight', ...
        'An ineligible or missing-signal stock received nonzero weight.');
end


function ranks = average_tie_ranks(values)
    [sortedValues, order] = sort(values, 'ascend');
    sortedRanks = zeros(size(sortedValues));
    first = 1;
    count = numel(sortedValues);
    while first <= count
        last = first;
        while last < count && sortedValues(last + 1) == sortedValues(first)
            last = last + 1;
        end
        sortedRanks(first:last) = (first + last) / 2;
        first = last + 1;
    end
    ranks = zeros(size(values));
    ranks(order) = sortedRanks;
end
