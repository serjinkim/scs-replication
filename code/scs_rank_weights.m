function [weights, diagnostics] = scs_rank_weights( ...
        signal, marketEquity, universeMask, minimumMarketShare)
% Weights of one characteristic-managed portfolio at formation: size screen,
% rank (average rank for ties), rank/(n+1), demean, scale to unit gross.
% Stocks with a missing signal or failing the screens get zero weight.

    signal = signal(:);
    marketEquity = marketEquity(:);
    assert(numel(signal) == numel(marketEquity), ...
        'signal and market equity have different lengths');

    if nargin < 3 || isempty(universeMask)
        universeMask = true(size(signal));
    else
        universeMask = logical(universeMask(:));
    end
    assert(numel(universeMask) == numel(signal), ...
        'universe mask and signal have different lengths');

    if nargin < 4 || isempty(minimumMarketShare)
        minimumMarketShare = 0.0001;
    end
    assert(isscalar(minimumMarketShare) && isfinite(minimumMarketShare) ...
        && minimumMarketShare >= 0 && minimumMarketShare < 1, ...
        'minimum market share must be a scalar in [0,1)');

    weights = zeros(size(signal));
    validMarket = universeMask & isfinite(marketEquity) & marketEquity > 0;
    aggregateMarketEquity = sum(marketEquity(validMarket));
    assert(isfinite(aggregateMarketEquity) && aggregateMarketEquity > 0, ...
        'no positive market equity in the universe');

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
        'weights do not sum to zero');
    assert(abs(diagnostics.gross_weight - 1) <= tolerance, ...
        'gross weight is not 1');
    assert(all(weights(~rankedMask) == 0), ...
        'nonzero weight on an ineligible or missing-signal stock');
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
