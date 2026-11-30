function table4 = scs_evaluate_oos_table(repoRoot, datasets, ff5Path, ...
        momentumPath, trainEnd, outputRoot)
%SCS_EVALUATE_OOS_TABLE Reproduce/extend the paper's MVE alpha exercise.
%
% Conventional OLS intercept standard errors are used because neither the
% paper nor released code identifies a different Table 4 convention. This
% unresolved convention is recorded in the repository README.

    rows = cell(numel(datasets), 1);
    for i = 1:numel(datasets)
        dataset = datasets(i);
        rawSpec = struct('cache_version', dataset.cache_version, ...
            'id', [dataset.id '_table4_raw'], ...
            'gridsize', 100, 'rotate_pc', false, 'devol', false, ...
            'kfold', dataset.kfold, 'paper_end', '', ...
            'train_end', trainEnd, ...
            'expected_assets', dataset.factor_count, ...
            'expected_start_month', dataset.paper_start, ...
            'expected_end_month', dataset.paper_end);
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
    expectedKey = scs_cache_key({inputPath, ff5Path, momentumPath}, ...
        specification);
    if isfile(outputPath)
        cached = load(outputPath, 'result');
        if isfield(cached.result, 'cache_key') ...
                && isequaln(cached.result.cache_key, expectedKey)
            result = cached.result;
        else
            result = scs_run_l1l2_case(repoRoot, inputPath, ff5Path, ...
                momentumPath, specification, outputPath);
        end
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
    strictSpec.expected_assets = dataset.factor_count;
    strictSpec.expected_start_month = dataset.paper_start;
    strictSpec.expected_end_month = dataset.paper_end;
    [dates, returns, market] = ...
        scs_load_managed_strict(dataset.path, strictSpec);
    [returns, train, test] = scs_prepare_oos_returns( ...
        dates, returns, market, trainEnd);
    expectedTestMonth = dateshift(datetime(trainEnd, ...
        'InputFormat', 'yyyy-MM-dd') + calmonths(1), 'start', 'month');
    actualTestMonth = dateshift(datetime(dates(find(test, 1)), ...
        'ConvertFrom', 'datenum'), 'start', 'month');
    assert(actualTestMonth == expectedTestMonth, ...
        'SCS:UnexpectedOOSStart', ...
        'Dataset %s does not begin its OOS sample in %s.', dataset.id, ...
        char(string(expectedTestMonth, 'yyyy-MM')));
    rTrain = returns(train, :);
    rTest = returns(test, :);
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
