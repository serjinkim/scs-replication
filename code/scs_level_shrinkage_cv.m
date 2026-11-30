function output = scs_level_shrinkage_cv(dates, returns, market, kfold, freq)
%SCS_LEVEL_SHRINKAGE_CV P&S eta=1 proportional-shrinkage comparison.
%
% Appendix B gives b = (1/(1+gamma))*Sigma^{-1}*mu. The horizontal
% coordinate is the prior root expected squared Sharpe ratio.

    r = demarket(returns, market);
    [T, n] = size(r);
    priorRootSr2 = logspace(-2, log10(2), 100);
    objective = nan(size(priorRootSr2));
    folds = nan(numel(priorRootSr2), kfold);
    parameters = struct('objective', 'CSR2', 'kfold', kfold, ...
        'freq', freq, 'ignore_scale', false);
    for i = 1:numel(priorRootSr2)
        fullPenalty = freq * n / (T * priorRootSr2(i) ^ 2);
        parameters.level_penalty = fullPenalty / (1 - 1 / kfold);
        [score, parameters, foldScore] = cross_validate( ...
            @level_estimator, dates, r, parameters);
        objective(i) = score(2);
        folds(i, :) = foldScore(:, 2)';
    end
    output.prior_root_sr2 = priorRootSr2;
    output.objective_out_of_sample = objective;
    output.cv_folds = folds;
end


function [coefficient, parameters] = level_estimator(covariance, meanReturn, parameters)
    coefficient = (pinv(covariance) * meanReturn) ...
        / (1 + parameters.level_penalty);
end
