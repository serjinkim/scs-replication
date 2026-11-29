function report = run_author_l2_benchmark(caseId, repoRoot, outputPath)
%RUN_AUTHOR_L2_BENCHMARK Run one frozen author-data L2 benchmark.
%
% This driver mirrors the non-plotting L2 portion of scs_main.m. It does not
% alter scs-og-code and does not claim to reproduce the defective L1/L2
% entry point. The output contains aggregate model results, never firm data.

    if nargin < 1 || isempty(caseId)
        caseId = 'ff25_daily_l2';
    end
    if nargin < 2 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);

    configPath = fullfile(repoRoot, 'code', 'config', ...
        'author_benchmarks.json');
    config = jsondecode(fileread(configPath));
    specification = find_case(config.cases, caseId);

    authorRoot = fullfile(repoRoot, 'scs-og-code');
    dataRoot = [fullfile(authorRoot, 'Data') filesep];
    assert(isfolder(authorRoot), 'SCS:MissingAuthorCode', ...
        'Author code directory not found: %s', authorRoot);

    addpath(authorRoot, '-begin');
    cleanupPath = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>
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
    estimates = SCS_L2est(dates, returns, market, ...
        specification.frequency, labels, parameters);
    runtimeSeconds = toc(timer);

    result = extract_result(estimates);
    report = struct();
    report.schema_version = 1;
    report.case_id = specification.id;
    report.case_status = specification.status;
    report.git_commit = current_git_commit(repoRoot);
    report.author_release_sha256 = author_release_sha256(repoRoot);
    report.config = specification;
    report.environment = matlab_environment();
    report.started_at_utc = startedAt;
    report.completed_at_utc = utc_timestamp();
    report.runtime_seconds = runtimeSeconds;
    report.input = input_summary(dates, returns, market, labels);
    report.result = result;

    if nargin < 3
        outputPath = fullfile(repoRoot, 'results', 'author_benchmark', ...
            [char(specification.id) '.json']);
    end
    if ~isempty(outputPath)
        write_json(outputPath, report);
        fprintf('Author L2 benchmark written to %s\n', outputPath);
    end
end


function specification = find_case(cases, caseId)
    identifiers = {cases.id};
    index = find(strcmp(identifiers, char(caseId)), 1);
    assert(~isempty(index), 'SCS:UnknownBenchmarkCase', ...
        'Unknown author benchmark case: %s', char(caseId));
    specification = cases(index);
    assert(strcmp(specification.estimator, 'SCS_L2est'), ...
        'SCS:UnsupportedEstimator', ...
        'This driver only runs the frozen L2 estimator.');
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


function result = extract_result(estimates)
    requiredFields = {'coeffsPaths', 'objL2_IS', 'objL2_OOS', ...
        'optimal_model_L2'};
    assert(all(isfield(estimates, requiredFields)), ...
        'SCS:IncompleteAuthorResult', ...
        'The author estimator did not return all required L2 fields.');

    [~, selectedIndex] = max(estimates.objL2_OOS);
    coefficientPaths = estimates.coeffsPaths;
    isObjectives = estimates.objL2_IS;
    oosObjectives = estimates.objL2_OOS;
    optimalCoefficients = estimates.optimal_model_L2.coefficients;
    numericValues = [coefficientPaths(:); isObjectives(:); ...
        oosObjectives(:); optimalCoefficients(:); ...
        estimates.optimal_model_L2.objective; ...
        estimates.optimal_model_L2.kappa; ...
        estimates.optimal_model_L2.SR];
    assert(all(isfinite(numericValues)), 'SCS:NonFiniteBenchmarkResult', ...
        'The author estimator returned non-finite benchmark values.');
    assert(max(abs(coefficientPaths(:, selectedIndex) - ...
        optimalCoefficients)) == 0, 'SCS:SelectedCoefficientMismatch', ...
        'Selected coefficients do not match the selected objective index.');

    result = struct();
    result.selected_grid_index = selectedIndex;
    result.coefficients_paths = coefficientPaths;
    result.objective_in_sample = isObjectives;
    result.objective_out_of_sample = oosObjectives;
    result.optimal = estimates.optimal_model_L2;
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
    manifestPath = fullfile(repoRoot, 'data', 'manifests', ...
        'author_release_checksums.json');
    manifest = jsondecode(fileread(manifestPath));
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
