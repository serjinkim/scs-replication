function [prepared, train, test] = scs_prepare_oos_returns( ...
        dates, returns, market, trainEnd)
%SCS_PREPARE_OOS_RETURNS Freeze de-marketing and scale in the train sample.

% This follows the author estimator's order: estimate market betas first,
% then normalize residual-return volatility. Both operations use only the
% declared training sample and are held fixed in the test sample.

    cutoff = datenum(char(trainEnd), 'yyyy-mm-dd');
    train = dates <= cutoff;
    test = dates > cutoff;
    assert(any(train) && any(test), 'SCS:EmptyOOSPartition', ...
        'The declared endpoint produces an empty train or test sample.');
    [trainResidual, beta] = demarket(returns(train, :), market(train));
    testResidual = demarket(returns(test, :), market(test), beta);
    assetVolatility = std(trainResidual, 0, 1);
    marketVolatility = std(market(train), 0);
    assert(all(isfinite(assetVolatility) & assetVolatility > 0) ...
        && isfinite(marketVolatility) && marketVolatility > 0, ...
        'SCS:InvalidTrainingVolatility', ...
        'Training residual volatility is not finite and positive.');
    scale = marketVolatility ./ assetVolatility;
    prepared = nan(size(returns));
    prepared(train, :) = trainResidual .* scale;
    prepared(test, :) = testResidual .* scale;
end
