function result = scs_run_l1l2_case(repoRoot, inputPath, ff5Path, ...
        momentumPath, specification, outputPath)
%SCS_RUN_L1L2_CASE Run one explicit raw/PC author-estimator case.

    authorRoot = fullfile(repoRoot, 'scs-og-code');
    compatRoot = scs_ensure_author_compat(repoRoot);
    addpath(authorRoot, '-end');
    addpath(compatRoot, '-begin');
    cleanup = onCleanup(@() cleanup_paths(authorRoot, compatRoot)); %#ok<NASGU>
    rng('default');

    [factorDates, factorReturns] = scs_load_factor_matrix( ...
        ff5Path, momentumPath);
    global ff_factors ff_factors_dates;
    ff_factors = factorReturns;
    ff_factors_dates = factorDates;

    [dates, returns, market, labels] = load_managed_portfolios( ...
        inputPath, true, 0.2, {});
    if isfield(specification, 'paper_end') && ~isempty(specification.paper_end)
        last = datenum(char(specification.paper_end), 'yyyy-mm-dd');
        keep = dates <= last;
        dates = dates(keep);
        returns = returns(keep, :);
        market = market(keep);
    end
    if isfield(specification, 'train_end') && ~isempty(specification.train_end)
        cutoff = datenum(char(specification.train_end), 'yyyy-mm-dd');
        training = dates <= cutoff;
        assert(any(training), 'SCS:EmptyTrainingScaleWindow', ...
            'No observations fall in the declared training window.');
        assetVolatility = std(returns(training, :), 0, 1);
        marketVolatility = std(market(training), 0);
        assert(all(isfinite(assetVolatility) & assetVolatility > 0) ...
            && isfinite(marketVolatility) && marketVolatility > 0, ...
            'SCS:InvalidTrainingVolatility', ...
            'Training-window volatility scaling is not finite and positive.');
        returns = returns .* (marketVolatility ./ assetVolatility);
    end
    parameters = struct();
    parameters.gridsize = specification.gridsize;
    parameters.contour_levelstep = 0.01;
    parameters.objective = 'CSR2';
    parameters.rotate_PC = specification.rotate_pc;
    parameters.demarket_unconditionally = true;
    parameters.devol_unconditionally = specification.devol;
    parameters.kfold = specification.kfold;
    parameters.plot_dof = false;
    parameters.plot_coefpaths = false;
    parameters.plot_objective = false;
    if isfield(specification, 'train_end') && ~isempty(specification.train_end)
        parameters.oos_test_date = char(specification.train_end);
    end
    estimates = SCS_L1L2est(dates, returns, market, 252, labels, parameters);

    result = struct();
    result.id = char(specification.id);
    result.rotate_pc = specification.rotate_pc;
    result.kfold = specification.kfold;
    result.input_path = char(inputPath);
    result.first_date = datestr(dates(1), 'yyyy-mm-dd');
    result.last_date = datestr(dates(end), 'yyyy-mm-dd');
    result.observations = numel(dates);
    result.assets = size(returns, 2);
    result.labels = labels;
    result.model = extract_estimates(estimates, labels, ...
        specification.rotate_pc);
    result.created_at_utc = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX'));
    folder = fileparts(outputPath);
    if ~isfolder(folder)
        mkdir(folder);
    end
    save(outputPath, 'result', '-v7.3');
end


function model = extract_estimates(estimates, labels, rotatePc)
    required = {'L2_kappa_grid', 'L2_penalty_grid', ...
        'L2_degrees_of_freedom', 'L2_standard_error_paths', ...
        'L2_cv_folds', 'objL2_IS', 'objL2_OOS', 'coeffsPaths', ...
        'optimal_model_L2', ...
        'L1_nonzero_grid', 'L1L2_cv_objective', ...
        'L1L2_cv_standard_error', 'L1L2_cv_folds', ...
        'optimal_model_L1L2'};
    assert(all(isfield(estimates, required)), 'SCS:IncompletePatchedResult', ...
        'Patched estimator did not return all required arrays.');
    model.l2.kappa_grid = estimates.L2_kappa_grid;
    model.l2.penalty_grid = estimates.L2_penalty_grid;
    model.l2.degrees_of_freedom = estimates.L2_degrees_of_freedom;
    model.l2.coefficients_paths = estimates.coeffsPaths;
    model.l2.standard_error_paths = estimates.L2_standard_error_paths;
    model.l2.cv_folds = estimates.L2_cv_folds;
    model.l2.objective_in_sample = estimates.objL2_IS;
    model.l2.objective_out_of_sample = estimates.objL2_OOS;
    model.l2.optimal = estimates.optimal_model_L2;
    model.l2.factor_labels = labels;
    if rotatePc
        model.l2.factor_labels = arrayfun(@(i) sprintf('PC%d', i), ...
            1:numel(labels), 'UniformOutput', false);
    end
    model.l2.absolute_t_statistics = abs( ...
        model.l2.optimal.coefficients ./ ...
        model.l2.optimal.standard_errors);
    model.l1l2.nonzero_grid = estimates.L1_nonzero_grid;
    model.l1l2.cv_objective = estimates.L1L2_cv_objective;
    model.l1l2.cv_standard_error = estimates.L1L2_cv_standard_error;
    model.l1l2.cv_folds = estimates.L1L2_cv_folds;
    model.l1l2.optimal = estimates.optimal_model_L1L2;
end


function cleanup_paths(authorRoot, compatRoot)
    rmpath(authorRoot);
    rmpath(compatRoot);
end
