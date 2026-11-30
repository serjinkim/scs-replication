function check = scs_l2_check(returns, market, kappa, rotatePc, devol, authorB)
%SCS_L2_CHECK Recompute the L2 SDF coefficients without the author's code.
%
% Paper eq. (30): b = (Sigma + gamma*I)^(-1) * mu, gamma = tr(Sigma)/(T*kappa^2)
% (kappa annualized with 252 days), on market-orthogonalized returns.
% The author's regcov.m also shrinks Sigma toward a scaled identity with
% weight n/(n+T), which the paper does not state; both versions are
% reported as the largest coefficient difference relative to max|b|.
% PC signs are arbitrary, so coefficients are compared in absolute value.

    beta = (market - mean(market))' * (returns - mean(returns)) ...
        / sum((market - mean(market)) .^ 2);
    r = returns - market * beta;
    if devol
        r = r ./ std(r) * std(market);
    end
    sigma = cov(r);
    if rotatePc
        [q, d] = eig(sigma);
        [~, order] = sort(diag(d), 'descend');
        r = r * q(:, order);
        sigma = cov(r);
    end
    [T, n] = size(r);
    mu = mean(r)';
    gamma = 252 * trace(sigma) / (T * kappa ^ 2);
    bPaper = (sigma + gamma * eye(n)) \ mu;
    a = n / (n + T);
    sigmaCode = a * trace(sigma) / n * eye(n) + (1 - a) * sigma;
    bCode = (sigmaCode + gamma * eye(n)) \ mu;

    scale = max(abs(authorB));
    check.paper_formula_rel_diff = max(abs(abs(bPaper) - abs(authorB))) / scale;
    check.author_covariance_rel_diff = max(abs(abs(bCode) - abs(authorB))) / scale;
    check.covariance_shrinkage_weight = a;
end
