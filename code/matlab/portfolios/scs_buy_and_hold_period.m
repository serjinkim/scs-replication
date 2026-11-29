function [portfolioReturns, endingHoldings, diagnostics] = ...
        scs_buy_and_hold_period(initialWeights, dailyReturns)
%SCS_BUY_AND_HOLD_PERIOD Evolve one managed portfolio between rebalances.
%
% initialWeights are formation-date dollar holdings per unit initial gross
% notional. Each daily result is P&L on those drifting holdings. Holdings are
% not renormalized within the period.

    initialWeights = initialWeights(:)';
    assert(isnumeric(dailyReturns) && ismatrix(dailyReturns) ...
        && isreal(dailyReturns), ...
        'SCS:InvalidDailyReturns', 'Daily returns must be a numeric matrix.');
    assert(size(dailyReturns, 2) == numel(initialWeights), ...
        'SCS:HoldingReturnSizeMismatch', ...
        'Daily return columns must match formation weights.');
    assert(all(isfinite(initialWeights)), 'SCS:NonFiniteInitialWeight', ...
        'Initial weights must all be finite.');

    initialNet = sum(initialWeights);
    initialGross = sum(abs(initialWeights));
    tolerance = 100 * eps(max(1, numel(initialWeights)));
    assert(abs(initialNet) <= tolerance, 'SCS:NonZeroInitialNetWeight', ...
        'Initial managed-portfolio weights must sum to zero.');
    assert(abs(initialGross - 1) <= tolerance, ...
        'SCS:NonUnitInitialGrossWeight', ...
        'Initial managed-portfolio weights must have unit gross exposure.');

    dayCount = size(dailyReturns, 1);
    portfolioReturns = zeros(dayCount, 1);
    holdings = initialWeights;
    for day = 1:dayCount
        returns = dailyReturns(day, :);
        held = holdings ~= 0;
        assert(all(isfinite(returns(held))), 'SCS:MissingHeldReturn', ...
            'Day %d has a missing return for a nonzero holding.', day);
        assert(all(returns(held) >= -1), 'SCS:ReturnBelowMinusOne', ...
            'Day %d has a simple return below -100%%.', day);

        returns(~held & ~isfinite(returns)) = 0;
        portfolioReturns(day) = sum(holdings .* returns);
        holdings = holdings .* (1 + returns);
    end

    endingHoldings = holdings(:);
    diagnostics = struct();
    diagnostics.day_count = dayCount;
    diagnostics.asset_count = numel(initialWeights);
    diagnostics.initial_net = initialNet;
    diagnostics.initial_gross = initialGross;
    diagnostics.ending_net = sum(holdings);
    diagnostics.ending_gross = sum(abs(holdings));
    diagnostics.cumulative_pnl = sum(portfolioReturns);
    diagnostics.accounting_residual = diagnostics.ending_net ...
        - initialNet - diagnostics.cumulative_pnl;

    accountingScale = max(1, sum(abs(portfolioReturns)));
    assert(abs(diagnostics.accounting_residual) ...
        <= 1000 * eps(accountingScale), 'SCS:HoldingAccountingMismatch', ...
        'Daily P&L does not reconcile to the change in net holdings.');
end
