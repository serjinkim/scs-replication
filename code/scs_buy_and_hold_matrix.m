function portfolioReturns = scs_buy_and_hold_matrix(weights, dailyReturns)
% Buy-and-hold daily returns over the month for many portfolios at once
% (weights: stocks x portfolios, dailyReturns: days x stocks).

    assert(size(dailyReturns, 2) == size(weights, 1), ...
        'dailyReturns columns do not match weight rows');
    net = sum(weights, 1);
    gross = sum(abs(weights), 1);
    valid = gross > 0;
    tolerance = 1e-10;
    assert(all(abs(net(valid)) <= tolerance), ...
        'a portfolio is not zero-net at formation');
    assert(all(abs(gross(valid) - 1) <= tolerance), ...
        'a portfolio is not unit gross at formation');

    holdings = weights;
    portfolioReturns = zeros(size(dailyReturns, 1), size(weights, 2));
    for day = 1:size(dailyReturns, 1)
        returns = dailyReturns(day, :)';
        held = any(holdings ~= 0, 2);
        assert(all(isfinite(returns(held))), ...
            'held stock has no return on day %d of the month', day);
        assert(all(returns(held) >= -1), ...
            'held stock has a daily return below -1');
        returns(~held & ~isfinite(returns)) = 0;
        portfolioReturns(day, :) = returns' * holdings;
        holdings = holdings .* (1 + returns);
    end
end
