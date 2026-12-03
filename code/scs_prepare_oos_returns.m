function [prepared, train, test] = scs_prepare_oos_returns( ...
        dates, returns, market, trainEnd)
% De-market and rescale returns with betas and vols from the train sample
% only, and apply the same betas and scaling to the test sample.

% Same order as the authors' estimator: market betas first, then scale the
% residuals to the market's volatility.

    cutoff = datenum(char(trainEnd), 'yyyy-mm-dd');
    train = dates <= cutoff;
    test = dates > cutoff;
    assert(any(train) && any(test), ...
        'empty train or test sample');
    [trainResidual, beta] = demarket(returns(train, :), market(train));
    testResidual = demarket(returns(test, :), market(test), beta);
    assetVolatility = std(trainResidual, 0, 1);
    marketVolatility = std(market(train), 0);
    assert(all(isfinite(assetVolatility) & assetVolatility > 0) ...
        && isfinite(marketVolatility) && marketVolatility > 0, ...
        'zero or NaN volatility in the train sample');
    scale = marketVolatility ./ assetVolatility;
    prepared = nan(size(returns));
    prepared(train, :) = trainResidual .* scale;
    prepared(test, :) = testResidual .* scale;
end
