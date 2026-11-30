function portfolioReturns = scs_buy_and_hold_matrix(weights, dailyReturns)
%SCS_BUY_AND_HOLD_MATRIX Apply many formation-weight portfolios at once.

    assert(size(dailyReturns, 2) == size(weights, 1), ...
        'SCS:HoldingReturnSizeMismatch', ...
        'Daily return columns must match formation-weight rows.');
    net = sum(weights, 1);
    gross = sum(abs(weights), 1);
    valid = gross > 0;
    tolerance = 1e-10;
    assert(all(abs(net(valid)) <= tolerance), 'SCS:NonZeroInitialNetWeight', ...
        'At least one managed portfolio is not zero net at formation.');
    assert(all(abs(gross(valid) - 1) <= tolerance), ...
        'SCS:NonUnitInitialGrossWeight', ...
        'At least one managed portfolio is not unit gross at formation.');

    holdings = weights;
    portfolioReturns = zeros(size(dailyReturns, 1), size(weights, 2));
    for day = 1:size(dailyReturns, 1)
        returns = dailyReturns(day, :)';
        held = any(holdings ~= 0, 2);
        assert(all(isfinite(returns(held))), 'SCS:MissingHeldReturn', ...
            'A held security has no daily return on %d within the month.', day);
        assert(all(returns(held) >= -1), 'SCS:ReturnBelowMinusOne', ...
            'A held security has a daily return below -100%%.');
        returns(~held & ~isfinite(returns)) = 0;
        portfolioReturns(day, :) = returns' * holdings;
        holdings = holdings .* (1 + returns);
    end
end
