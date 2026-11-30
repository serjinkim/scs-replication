function table4 = scs_evaluate_oos_table(repoRoot, datasets, ff5Path, ...
        momentumPath, trainEnd, outputRoot)
%SCS_EVALUATE_OOS_TABLE Reproduce/extend the paper's MVE alpha exercise.
%
% Conventional OLS intercept standard errors are used because neither the
% paper nor released code identifies a different Table 4 convention. This
% is recorded as an explicit unresolved assumption in REPLICATION_NOTES.md.

    rows = cell(numel(datasets), 1);
    for i = 1:numel(datasets)
        dataset = datasets(i);
        rawSpec = struct('id', [dataset.id '_table4_raw'], ...
            'gridsize', 100, 'rotate_pc', false, 'devol', false, ...
            'kfold', dataset.kfold, 'paper_end', '', ...
            'train_end', trainEnd);
        pcSpec = rawSpec;
        pcSpec.id = [dataset.id '_table4_pc'];
        pcSpec.rotate_pc = true;
        rawResult = load_or_run(repoRoot, dataset.path, ff5Path, ...
            momentumPath, rawSpec, fullfile(outputRoot, ...
            [rawSpec.id '.mat']));
        pcResult = load_or_run(repoRoot, dataset.path, ff5Path, ...
            momentumPath, pcSpec, fullfile(outputRoot, [pcSpec.id '.mat']));
        rows{i} = evaluate_row(repoRoot, dataset, rawResult, pcResult, ...
            ff5Path, momentumPath, trainEnd);
    end
    table4 = vertcat(rows{:});
end


function result = load_or_run(repoRoot, inputPath, ff5Path, ...
        momentumPath, specification, outputPath)
    if isfile(outputPath)
        cached = load(outputPath, 'result');
        result = cached.result;
    else
        result = scs_run_l1l2_case(repoRoot, inputPath, ff5Path, ...
            momentumPath, specification, outputPath);
    end
end


function output = evaluate_row(repoRoot, dataset, rawResult, pcResult, ...
        ff5Path, momentumPath, trainEnd)
    authorRoot = fullfile(repoRoot, 'scs-og-code');
    addpath(authorRoot, '-begin');
    cleanup = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>
    [dates, returns, market] = load_managed_portfolios( ...
        dataset.path, true, 0.2, {});
    cutoff = datenum(trainEnd, 'yyyy-mm-dd');
    train = dates <= cutoff;
    test = dates > cutoff;
    assert(any(train) && any(test), 'SCS:EmptyOOSPartition', ...
        'Dataset %s has an empty train or test partition.', dataset.id);
    assetVolatility = std(returns(train, :), 0, 1);
    marketVolatility = std(market(train), 0);
    assert(all(isfinite(assetVolatility) & assetVolatility > 0) ...
        && isfinite(marketVolatility) && marketVolatility > 0, ...
        'SCS:InvalidTrainingVolatility', ...
        'Training-window volatility scaling is not finite and positive.');
    returns = returns .* (marketVolatility ./ assetVolatility);
    [rTrain, beta] = demarket(returns(train, :), market(train));
    rTest = demarket(returns(test, :), market(test), beta);
    fullCoefficient = rawResult.model.l2.optimal.coefficients;
    fullMve = rTest * fullCoefficient;

    charSparseCoefficient = sparse_coefficient(rTrain, rawResult.model, 5);
    charSparse = rTest * charSparseCoefficient;
    [rotation, ~] = svd(regcov(rTrain));
    pcTrain = rTrain * rotation;
    pcTest = rTest * rotation;
    pcSparseCoefficient = sparse_coefficient(pcTrain, pcResult.model, 5);
    pcSparse = pcTest * pcSparseCoefficient;

    [factorDates, factors] = scs_load_factor_matrix(ff5Path, momentumPath);
    [found, factorRows] = ismember(dates, factorDates);
    assert(all(found), 'SCS:MissingBenchmarkFactorDate', ...
        'FF6 factors do not cover all managed-return dates.');
    factors = factors(factorRows, :);
    [factorTrain, factorBeta] = demarket(factors(train, :), market(train));
    factorTest = demarket(factors(test, :), market(test), factorBeta);
    factorWeights = pinv(regcov(factorTrain)) * mean(factorTrain)';
    ff6 = factorTest * factorWeights;

    fullMve = fullMve / std(fullMve) * std(market(test));
    [capmAlpha, capmSe] = alpha_and_se(fullMve, []);
    [ffAlpha, ffSe] = alpha_and_se(fullMve, ff6);
    [charAlpha, charSe] = alpha_and_se(fullMve, charSparse);
    [pcAlpha, pcSe] = alpha_and_se(fullMve, pcSparse);
    output = table(string(dataset.id), capmAlpha, capmSe, ffAlpha, ffSe, ...
        charAlpha, charSe, pcAlpha, pcSe, ...
        'VariableNames', {'sdf_factors', 'capm_alpha', 'capm_se', ...
        'ff6_alpha', 'ff6_se', 'char_sparse_alpha', 'char_sparse_se', ...
        'pc_sparse_alpha', 'pc_sparse_se'});
end


function coefficient = sparse_coefficient(returns, model, targetCount)
    [~, l1Index] = min(abs(model.l1l2.nonzero_grid - targetCount));
    assert(model.l1l2.nonzero_grid(l1Index) == targetCount, ...
        'SCS:SparseCountUnavailable', ...
        'The author L1 grid does not include %d factors.', targetCount);
    [~, l2Index] = max(model.l1l2.cv_objective(:, l1Index));
    parameters = struct();
    parameters.L2pen = model.l2.penalty_grid(l2Index);
    parameters.stop = -targetCount;
    parameters.storepath = false;
    coefficient = elasticnet_sdf_HJdist( ...
        regcov(returns), mean(returns)', parameters);
    assert(sum(coefficient ~= 0) <= targetCount, ...
        'SCS:SparseCoefficientCount', ...
        'Sparse full-sample fit retained more than %d factors.', targetCount);
end


function [alpha, standardError] = alpha_and_se(dependent, benchmark)
    if isempty(benchmark)
        design = ones(numel(dependent), 1);
    else
        design = [ones(numel(dependent), 1), benchmark(:)];
    end
    coefficient = design \ dependent(:);
    residual = dependent(:) - design * coefficient;
    variance = (residual' * residual) / (numel(dependent) - size(design, 2));
    covariance = variance * pinv(design' * design);
    alpha = coefficient(1) * 252 * 100;
    standardError = sqrt(covariance(1, 1)) * 252 * 100;
end
