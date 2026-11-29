function report = run_appendix_table_03_available_benchmark(repoRoot)
%RUN_APPENDIX_TABLE_03_AVAILABLE_BENCHMARK Check released-input PC shares.
%
% The author release contains inputs for FF25 and 50 anomalies only. This
% driver verifies those two Appendix Table 3 panels without claiming that the
% five-panel target is complete.

    if nargin < 1 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);
    startedAt = utc_timestamp();
    timer = tic;

    authorRoot = fullfile(repoRoot, 'scs-og-code');
    dataRoot = [fullfile(authorRoot, 'Data') filesep];
    validationRoot = fullfile(repoRoot, 'code', 'matlab', 'validation');
    addpath(authorRoot, '-begin');
    cleanupAuthor = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>
    addpath(validationRoot, '-begin');
    cleanupValidation = onCleanup(@() rmpath(validationRoot)); %#ok<NASGU>

    config = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'published_appendix_table_03.json')));

    [ffDates, ffReturns, ffMarket] = load_ff25(dataRoot, true, 0, inf);
    validate_panel(ffDates, ffReturns, ffMarket, 24140, 25, ...
        '1926-07-01', '2017-12-29');
    [ffVariance, ffCumulative, ffDiagnostics] = scs_pc_variance( ...
        ffReturns, ffMarket, true);

    anomalyPath = fullfile(dataRoot, 'Instruments', ...
        'managed_portfolios_anom_d_50.csv');
    [anomalyDates, anomalyReturns, anomalyMarket] = ...
        load_managed_portfolios(anomalyPath, true, 0.2, ...
        {'rX_', 'r2_', 'r3_'});
    validate_panel(anomalyDates, anomalyReturns, anomalyMarket, 11141, 50, ...
        '1973-11-01', '2017-12-29');
    [anomalyVariance, anomalyCumulative, anomalyDiagnostics] = ...
        scs_pc_variance(anomalyReturns, anomalyMarket, false);

    ffPublished = find_dataset(config.datasets, 'ff25');
    anomalyPublished = find_dataset(config.datasets, 'anomaly50');
    ffVerification = compare_points( ...
        ffVariance, ffCumulative, ffPublished, ...
        config.comparison_half_width);
    anomalyVerification = compare_points( ...
        anomalyVariance, anomalyCumulative, anomalyPublished, ...
        config.comparison_half_width);

    report = struct();
    report.schema_version = 1;
    report.target_id = config.target_id;
    report.coverage_status = 'available_author_inputs_only';
    report.complete_target = false;
    report.covered_datasets = {'ff25', 'anomaly50'};
    report.missing_datasets = {'wfr80', 'anomaly1375', 'wfr3400'};
    report.available_panels_pass = ffVerification.pass && ...
        anomalyVerification.pass;
    report.git_commit = current_git_commit(repoRoot);
    report.author_release_sha256 = author_release_sha256(repoRoot);
    report.started_at_utc = startedAt;
    report.completed_at_utc = utc_timestamp();
    report.runtime_seconds = toc(timer);
    report.datasets = struct();
    report.datasets.ff25 = panel_result(ffVariance, ffCumulative, ...
        ffDiagnostics, ffVerification);
    report.datasets.anomaly50 = panel_result( ...
        anomalyVariance, anomalyCumulative, anomalyDiagnostics, ...
        anomalyVerification);

    outputPath = fullfile(repoRoot, 'results', 'author_benchmark', ...
        'appendix_table_03_available.json');
    write_json(outputPath, report);
    fprintf('Available Appendix Table 3 benchmark written to %s\n', ...
        outputPath);
    assert(report.available_panels_pass, ...
        'SCS:AppendixTable03AvailableMismatch', ...
        'One or more available Appendix Table 3 panels failed.');
end


function validate_panel(dates, returns, market, expectedRows, ...
        expectedAssets, expectedStart, expectedEnd)
    assert(numel(dates) == expectedRows, 'SCS:UnexpectedPCRowCount', ...
        'Expected %d rows, found %d.', expectedRows, numel(dates));
    assert(size(returns, 2) == expectedAssets, ...
        'SCS:UnexpectedPCAssetCount', 'Expected %d assets, found %d.', ...
        expectedAssets, size(returns, 2));
    assert(size(returns, 1) == numel(dates) && ...
        numel(market) == numel(dates), 'SCS:PCInputSizeMismatch', ...
        'Dates, returns, and market inputs do not align.');
    assert(all(diff(dates) > 0), 'SCS:NonUniquePCDates', ...
        'PC input dates must be strictly increasing.');
    assert(strcmp(datestr(dates(1), 'yyyy-mm-dd'), expectedStart), ...
        'SCS:UnexpectedPCStartDate', 'Unexpected first PC input date.');
    assert(strcmp(datestr(dates(end), 'yyyy-mm-dd'), expectedEnd), ...
        'SCS:UnexpectedPCEndDate', 'Unexpected last PC input date.');
end


function specification = find_dataset(datasets, identifier)
    identifiers = {datasets.dataset_id};
    index = find(strcmp(identifiers, identifier), 1);
    assert(~isempty(index), 'SCS:MissingPCPublishedDataset', ...
        'Published PC dataset not found: %s', identifier);
    specification = datasets(index);
end


function verification = compare_points(variance, cumulative, ...
        specification, tolerance)
    points = specification.points;
    count = numel(points);
    pc = zeros(count, 1);
    publishedVariance = zeros(count, 1);
    observedVariance = zeros(count, 1);
    publishedCumulative = zeros(count, 1);
    observedCumulative = zeros(count, 1);
    for i = 1:count
        pc(i) = points(i).pc;
        publishedVariance(i) = points(i).variance;
        observedVariance(i) = variance(pc(i));
        publishedCumulative(i) = points(i).cumulative;
        observedCumulative(i) = cumulative(pc(i));
    end
    varianceError = abs(observedVariance - publishedVariance);
    cumulativeError = abs(observedCumulative - publishedCumulative);
    verification = struct();
    verification.pc = pc;
    verification.published_variance_percent = publishedVariance;
    verification.observed_variance_percent = observedVariance;
    verification.published_cumulative_percent = publishedCumulative;
    verification.observed_cumulative_percent = observedCumulative;
    verification.variance_pass = varianceError <= tolerance;
    verification.cumulative_pass = cumulativeError <= tolerance;
    verification.max_variance_absolute_error = max(varianceError);
    verification.max_cumulative_absolute_error = max(cumulativeError);
    verification.pass = all(verification.variance_pass) && ...
        all(verification.cumulative_pass);
end


function result = panel_result(variance, cumulative, diagnostics, verification)
    result = struct();
    result.variance_percent = variance;
    result.cumulative_percent = cumulative;
    result.diagnostics = diagnostics;
    result.verification = verification;
end


function value = author_release_sha256(repoRoot)
    manifest = jsondecode(fileread(fullfile(repoRoot, 'data', 'manifests', ...
        'author_release_checksums.json')));
    value = manifest.aggregate_sha256;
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
        'Unable to open PC benchmark output: %s', path);
    cleanupFile = onCleanup(@() fclose(fileID)); %#ok<NASGU>
    fprintf(fileID, '%s\n', encoded);
end
