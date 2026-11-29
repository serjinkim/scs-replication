function report = run_author_l1l2_benchmark(caseId, repoRoot, outputPath)
%RUN_AUTHOR_L1L2_BENCHMARK Run one instrumented author L1/L2 benchmark.
%
% Results from this driver are patched-author-code results. The compatibility
% build changes no estimator or cross-validation call, but it repairs the
% entry-point name, exposes computed outputs, and honors the plotting flag.

    if nargin < 1 || isempty(caseId)
        caseId = 'ff25_daily_l1l2_raw';
    end
    if nargin < 2 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);

    config = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'author_benchmarks.json')));
    specification = find_case(config.cases, caseId);
    [compatRoot, compatManifest] = build_compatibility_copy(repoRoot);

    authorRoot = fullfile(repoRoot, 'scs-og-code');
    dataRoot = [fullfile(authorRoot, 'Data') filesep];
    addpath(authorRoot, '-begin');
    cleanupAuthorPath = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>
    addpath(compatRoot, '-begin');
    cleanupCompatPath = onCleanup(@() rmpath(compatRoot)); %#ok<NASGU>

    expectedEntrypoint = fullfile(compatRoot, 'SCS_L1L2est.m');
    resolvedEntrypoint = which('SCS_L1L2est');
    assert(strcmp(resolvedEntrypoint, expectedEntrypoint), ...
        'SCS:WrongL1L2Entrypoint', ...
        'Expected %s, but MATLAB resolved %s.', ...
        expectedEntrypoint, resolvedEntrypoint);
    rng('default');

    factorStart = datenum(config.factor_sample_start, 'yyyy-mm-dd');
    sampleEnd = datenum(specification.sample_end, 'yyyy-mm-dd');
    [factorDates, factorReturns, ~] = load_ff_anomalies( ...
        dataRoot, specification.daily, factorStart, sampleEnd);
    global ff_factors ff_factors_dates;
    ff_factors = factorReturns;
    ff_factors_dates = factorDates;

    [dates, returns, market, labels, parameters] = load_case( ...
        dataRoot, specification, sampleEnd);
    validate_inputs(dates, returns, market, labels, specification);

    startedAt = utc_timestamp();
    timer = tic;
    estimates = SCS_L1L2est(dates, returns, market, ...
        specification.frequency, labels, parameters);
    runtimeSeconds = toc(timer);

    report = struct();
    report.schema_version = 1;
    report.case_id = specification.id;
    report.result_status = 'patched_author_code';
    report.git_commit = current_git_commit(repoRoot);
    report.author_release_sha256 = author_release_sha256(repoRoot);
    report.compatibility_patch = compatManifest;
    report.config = specification;
    report.environment = matlab_environment();
    report.started_at_utc = startedAt;
    report.completed_at_utc = utc_timestamp();
    report.runtime_seconds = runtimeSeconds;
    report.input = input_summary(dates, returns, market, labels);
    report.result = extract_result(estimates, labels, specification);

    if nargin < 3
        outputPath = fullfile(repoRoot, 'results', 'author_benchmark', ...
            [char(specification.id) '.json']);
    end
    if ~isempty(outputPath)
        write_json(outputPath, report);
        fprintf('Patched author L1/L2 benchmark written to %s\n', outputPath);
    end
end


function specification = find_case(cases, caseId)
    identifiers = {cases.id};
    index = find(strcmp(identifiers, char(caseId)), 1);
    assert(~isempty(index), 'SCS:UnknownBenchmarkCase', ...
        'Unknown author benchmark case: %s', char(caseId));
    specification = cases(index);
    assert(strcmp(specification.estimator, 'SCS_L1L2est'), ...
        'SCS:UnsupportedEstimator', ...
        'This driver only runs patched author L1/L2 cases.');
    assert(strcmp(specification.status, 'patched_author_code'), ...
        'SCS:IncorrectResultStatus', ...
        'L1/L2 cases must be labeled patched_author_code.');
end


function [compatRoot, manifest] = build_compatibility_copy(repoRoot)
    builder = fullfile(repoRoot, 'code', 'python', ...
        'build_author_compat.py');
    command = sprintf('python3 "%s"', builder);
    [status, output] = system(command);
    assert(status == 0, 'SCS:CompatibilityBuildFailed', ...
        'Compatibility build failed:\n%s', output);
    manifestPath = fullfile(repoRoot, 'data', 'manifests', ...
        'author_compat_patch.json');
    manifest = jsondecode(fileread(manifestPath));
    assert(strcmp(manifest.source_sha256, ...
        '74304db82004dc986e100579622510d2233d558d89923795829b547d7fa0081c'), ...
        'SCS:UnexpectedCompatibilitySource', ...
        'Compatibility manifest has the wrong author source hash.');
    compatRoot = fullfile(repoRoot, 'data', 'interim', 'author_compat');
end


function [dates, returns, market, labels, parameters] = load_case( ...
        dataRoot, specification, sampleEnd)
    parameters = base_parameters(specification);

    switch char(specification.dataset)
        case 'ff25'
            [dates, returns, market, data, labels] = load_ff25( ...
                dataRoot, specification.daily, 0, sampleEnd);
            parameters.smb = data.SMB;
            parameters.hml = data.HML;
            parameters.L2_table_rows = 10;
            parameters.table_L2coefs_posneg_sort = ...
                ~specification.rotate_pc;
            parameters.table_L2coefs_extra_space = ...
                specification.rotate_pc;
            parameters.L2_sort_loc = 'OLS';
        case 'anomaly50'
            inputPath = fullfile(dataRoot, 'Instruments', ...
                'managed_portfolios_anom_d_50.csv');
            [dates, returns, market, labels] = load_managed_portfolios( ...
                inputPath, specification.daily, 0.2, ...
                {'rX_', 'r2_', 'r3_'});
            parameters.L1_truncPath = true;
        otherwise
            error('SCS:UnknownDataset', 'Unknown benchmark dataset: %s', ...
                char(specification.dataset));
    end
end


function parameters = base_parameters(specification)
    parameters = struct();
    parameters.gridsize = specification.gridsize;
    parameters.contour_levelstep = 0.01;
    parameters.objective = char(specification.objective);
    parameters.rotate_PC = specification.rotate_pc;
    parameters.demarket_unconditionally = ...
        specification.demarket_unconditionally;
    parameters.devol_unconditionally = ...
        specification.devol_unconditionally;
    parameters.kfold = specification.kfold;
    parameters.plot_dof = false;
    parameters.plot_coefpaths = false;
    parameters.plot_objective = false;
end


function validate_inputs(dates, returns, market, labels, specification)
    assert(size(dates, 2) == 1, 'SCS:InvalidDates', ...
        'Dates must be a column vector.');
    assert(all(diff(dates) > 0), 'SCS:NonUniqueDates', ...
        'Dates must be strictly increasing and unique.');
    assert(size(returns, 1) == numel(dates), ...
        'SCS:ReturnDateMismatch', 'Return rows do not match dates.');
    assert(numel(market) == numel(dates), 'SCS:MarketDateMismatch', ...
        'Market rows do not match dates.');
    assert(numel(dates) == specification.expected_rows, ...
        'SCS:UnexpectedRowCount', 'Expected %d rows, found %d.', ...
        specification.expected_rows, numel(dates));
    assert(size(returns, 2) == specification.expected_assets, ...
        'SCS:UnexpectedAssetCount', 'Expected %d assets, found %d.', ...
        specification.expected_assets, size(returns, 2));
    assert(numel(labels) == specification.expected_assets, ...
        'SCS:UnexpectedLabelCount', 'Expected %d labels, found %d.', ...
        specification.expected_assets, numel(labels));
    assert(strcmp(datestr(dates(1), 'yyyy-mm-dd'), ...
        specification.expected_first_date), 'SCS:UnexpectedStartDate', ...
        'Unexpected first input date.');
    assert(strcmp(datestr(dates(end), 'yyyy-mm-dd'), ...
        specification.expected_last_date), 'SCS:UnexpectedEndDate', ...
        'Unexpected last input date.');
    finiteReturns = isfinite(returns);
    assert(all(finiteReturns(:)), 'SCS:NonFiniteReturns', ...
        'Returns contain non-finite values.');
    assert(all(isfinite(market)), 'SCS:NonFiniteMarket', ...
        'Market returns contain non-finite values.');
end


function result = extract_result(estimates, labels, specification)
    requiredFields = {'coeffsPaths', 'objL2_IS', 'objL2_OOS', ...
        'optimal_model_L2', 'L2_kappa_grid', 'L2_penalty_grid', ...
        'L2_degrees_of_freedom', 'L2_cv_folds', ...
        'L2_standard_error_paths', 'L1_nonzero_grid', ...
        'L1L2_cv_objective', 'L1L2_cv_standard_error', ...
        'L1L2_cv_folds', 'L1L2_cv_coefficients_at_selected_l2', ...
        'optimal_model_L1L2'};
    assert(all(isfield(estimates, requiredFields)), ...
        'SCS:IncompletePatchedResult', ...
        'The compatibility estimator did not return all required fields.');

    selected = estimates.optimal_model_L1L2;
    assert(isfield(estimates.optimal_model_L2, 'standard_errors'), ...
        'SCS:MissingL2StandardErrors', ...
        'The compatibility estimator did not return selected L2 errors.');
    assert(selected.nonzero_count == ...
        estimates.L1_nonzero_grid(selected.l1_grid_index), ...
        'SCS:L1SelectionMismatch', ...
        'Selected nonzero count does not match the L1 grid index.');
    assert(selected.kappa == estimates.L2_kappa_grid( ...
        selected.l2_grid_index), 'SCS:L2SelectionMismatch', ...
        'Selected kappa does not match the L2 grid index.');
    assert(selected.objective == estimates.L1L2_cv_objective( ...
        selected.l2_grid_index, selected.l1_grid_index), ...
        'SCS:L1L2ObjectiveMismatch', ...
        'Selected objective does not match the CV surface.');
    assert(numel(estimates.L1L2_cv_coefficients_at_selected_l2) == ...
        numel(estimates.L1_nonzero_grid), ...
        'SCS:CoefficientPathLengthMismatch', ...
        'Fold coefficient paths do not match the L1 grid.');

    numericValues = [estimates.coeffsPaths(:); ...
        estimates.objL2_IS(:); estimates.objL2_OOS(:); ...
        estimates.L2_kappa_grid(:); estimates.L2_penalty_grid(:); ...
        estimates.L2_degrees_of_freedom(:); ...
        estimates.L2_cv_folds(:); estimates.L2_standard_error_paths(:); ...
        estimates.L1_nonzero_grid(:); ...
        estimates.L1L2_cv_objective(:); ...
        estimates.L1L2_cv_standard_error(:); ...
        estimates.L1L2_cv_folds(:)];
    numericValues = [numericValues; fold_coefficients( ...
        estimates.L1L2_cv_coefficients_at_selected_l2)];
    assert(all(isfinite(numericValues)), 'SCS:NonFiniteBenchmarkResult', ...
        'The patched author estimator returned non-finite values.');

    l2StandardErrors = estimates.optimal_model_L2.standard_errors;
    assert(all(l2StandardErrors > 0), 'SCS:InvalidL2StandardErrors', ...
        'Selected L2 standard errors must be strictly positive.');
    l2AbsoluteTStatistics = abs( ...
        estimates.optimal_model_L2.coefficients ./ l2StandardErrors);
    assert(all(isfinite(l2AbsoluteTStatistics)), ...
        'SCS:NonFiniteL2TStatistics', ...
        'Selected L2 t-statistics contain non-finite values.');

    result = struct();
    result.l2 = struct();
    result.l2.kappa_grid = estimates.L2_kappa_grid;
    result.l2.penalty_grid = estimates.L2_penalty_grid;
    result.l2.degrees_of_freedom = estimates.L2_degrees_of_freedom;
    result.l2.coefficients_paths = estimates.coeffsPaths;
    result.l2.standard_error_paths = estimates.L2_standard_error_paths;
    result.l2.objective_in_sample = estimates.objL2_IS;
    result.l2.objective_out_of_sample = estimates.objL2_OOS;
    result.l2.cv_folds = estimates.L2_cv_folds;
    result.l2.optimal = estimates.optimal_model_L2;
    result.l2.factor_labels = factor_labels( ...
        labels, specification.rotate_pc);
    result.l2.absolute_t_statistics = l2AbsoluteTStatistics;
    result.l1l2 = struct();
    result.l1l2.nonzero_grid = estimates.L1_nonzero_grid;
    result.l1l2.cv_objective = estimates.L1L2_cv_objective;
    result.l1l2.cv_standard_error = estimates.L1L2_cv_standard_error;
    result.l1l2.cv_folds = estimates.L1L2_cv_folds;
    result.l1l2.coefficients_at_selected_l2_by_fold = ...
        estimates.L1L2_cv_coefficients_at_selected_l2;
    result.l1l2.optimal = estimates.optimal_model_L1L2;
end


function labelsOut = factor_labels(labelsIn, rotatePC)
    if rotatePC
        labelsOut = arrayfun(@(index) sprintf('PC%d', index), ...
            1:numel(labelsIn), 'UniformOutput', false);
    else
        labelsOut = reshape(labelsIn, 1, []);
    end
end


function values = fold_coefficients(paths)
    values = [];
    for i = 1:numel(paths)
        folds = paths{i};
        assert(iscell(folds), 'SCS:InvalidFoldCoefficients', ...
            'Expected one coefficient cell per CV fold.');
        for j = 1:numel(folds)
            values = [values; folds{j}(:)]; %#ok<AGROW>
        end
    end
end


function summary = input_summary(dates, returns, market, labels)
    summary = struct();
    summary.rows = numel(dates);
    summary.assets = size(returns, 2);
    summary.first_date = datestr(dates(1), 'yyyy-mm-dd');
    summary.last_date = datestr(dates(end), 'yyyy-mm-dd');
    summary.labels = labels;
    summary.market_mean = mean(market);
    summary.market_standard_deviation = std(market);
end


function value = author_release_sha256(repoRoot)
    manifest = jsondecode(fileread(fullfile(repoRoot, 'data', ...
        'manifests', 'author_release_checksums.json')));
    value = manifest.aggregate_sha256;
end


function environment = matlab_environment()
    environment.version = version;
    environment.release = version('-release');
    environment.computer = computer;
    products = ver;
    environment.products = arrayfun(@(item) struct( ...
        'name', item.Name, 'version', item.Version, ...
        'release', item.Release), products);
end


function commit = current_git_commit(repoRoot)
    command = sprintf('git -C "%s" rev-parse HEAD', repoRoot);
    [status, output] = system(command);
    assert(status == 0, 'SCS:GitCommitUnavailable', ...
        'Unable to determine the current Git commit.');
    commit = strtrim(output);
end


function canonicalPath = canonical_directory(path)
    path = char(path);
    assert(isfolder(path), 'SCS:MissingRepository', ...
        'Repository directory not found: %s', path);
    originalDirectory = pwd;
    cleanupDirectory = onCleanup(@() cd(originalDirectory)); %#ok<NASGU>
    cd(path);
    canonicalPath = pwd;
end


function value = utc_timestamp()
    value = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ss.SSSXXX'));
end


function write_json(path, value)
    directory = fileparts(path);
    if ~isfolder(directory)
        mkdir(directory);
    end
    encoded = jsonencode(value);
    fileID = fopen(path, 'w');
    assert(fileID >= 0, 'SCS:ResultWriteFailure', ...
        'Unable to open benchmark output: %s', path);
    cleanupFile = onCleanup(@() fclose(fileID)); %#ok<NASGU>
    fprintf(fileID, '%s\n', encoded);
end
