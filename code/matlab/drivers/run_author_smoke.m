function report = run_author_smoke(repoRoot)
%RUN_AUTHOR_SMOKE Validate the released loaders and bundled author inputs.
%
% This is a lightweight Gate 0 check. It does not estimate an SDF or create
% paper figures. It records only environment and aggregate input metadata.

    if nargin < 1 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);
    authorRoot = fullfile(repoRoot, 'scs-og-code');
    dataRoot = [fullfile(authorRoot, 'Data') filesep];
    outputPath = fullfile(repoRoot, 'data', 'manifests', 'author_matlab_smoke.json');

    assert(isfolder(authorRoot), 'SCS:MissingAuthorCode', ...
        'Author code directory not found: %s', authorRoot);
    assert(isfolder(dataRoot), 'SCS:MissingAuthorData', ...
        'Author data directory not found: %s', dataRoot);

    addpath(authorRoot, '-begin');
    cleanupPath = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>

    requiredFunctions = {
        'load_ff25', ...
        'load_ff_anomalies', ...
        'load_managed_portfolios', ...
        'SCS_L2est', ...
        'SCS_L1L2est'};
    resolved = struct();
    for i = 1:numel(requiredFunctions)
        name = requiredFunctions{i};
        location = which(name);
        assert(~isempty(location), 'SCS:MissingFunction', ...
            'Required author function is not resolvable: %s', name);
        resolved.(name) = location;
    end

    report = struct();
    report.manifest_version = 1;
    report.git_commit = current_git_commit(repoRoot);
    report.matlab = matlab_environment();
    report.resolved_functions = resolved;

    [dates, returns, market, ~, labels] = load_ff25(dataRoot, true, 0, inf);
    report.datasets.ff25_daily = summarize_panel( ...
        dates, returns, market, labels, 25, '1926-07-01', '2017-12-29');

    [dates, returns, market, ~, labels] = load_ff25(dataRoot, false, 0, inf);
    report.datasets.ff25_monthly = summarize_panel( ...
        dates, returns, market, labels, 25, '1926-07-31', '2017-12-31');

    dailyAnomalyPath = fullfile(dataRoot, 'Instruments', ...
        'managed_portfolios_anom_d_50.csv');
    [dates, returns, market, labels] = load_managed_portfolios( ...
        dailyAnomalyPath, true, 0.2, {'rX_', 'r2_', 'r3_'});
    report.datasets.anomaly_daily = summarize_panel( ...
        dates, returns, market, labels, 50, '1973-11-01', '2017-12-31', true);

    monthlyAnomalyPath = fullfile(dataRoot, 'Instruments', ...
        'managed_portfolios_anom_50.csv');
    [dates, returns, market, labels] = load_managed_portfolios( ...
        monthlyAnomalyPath, false, 0.2, {'rX_', 'r2_', 'r3_'});
    report.datasets.anomaly_monthly = summarize_panel( ...
        dates, returns, market, labels, 50, '1973-11-01', '2017-12-31', true);

    report.author_entrypoint_declaration = first_function_declaration( ...
        fullfile(authorRoot, 'SCS_L1L2est.m'));
    report.completed_at_utc = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ss.SSSXXX'));

    outputDirectory = fileparts(outputPath);
    if ~isfolder(outputDirectory)
        mkdir(outputDirectory);
    end
    write_json(outputPath, report);
    fprintf('Author MATLAB smoke manifest written to %s\n', outputPath);
end


function summary = summarize_panel(dates, returns, market, labels, ...
        expectedAssets, expectedStart, expectedEnd, compareMonthOnly)
    if nargin < 8
        compareMonthOnly = false;
    end
    assert(isvector(dates) && size(dates, 1) == numel(dates), ...
        'SCS:InvalidDates', 'Dates must be a column vector.');
    assert(all(diff(dates) > 0), 'SCS:NonUniqueDates', ...
        'Dates must be strictly increasing and unique.');
    assert(size(returns, 1) == numel(dates), 'SCS:ReturnDateMismatch', ...
        'Return rows do not match dates.');
    assert(numel(market) == numel(dates), 'SCS:MarketDateMismatch', ...
        'Market rows do not match dates.');
    assert(size(returns, 2) == expectedAssets, 'SCS:UnexpectedAssetCount', ...
        'Expected %d assets, found %d.', expectedAssets, size(returns, 2));
    assert(numel(labels) == expectedAssets, 'SCS:UnexpectedLabelCount', ...
        'Expected %d labels, found %d.', expectedAssets, numel(labels));
    finiteReturns = isfinite(returns);
    assert(all(finiteReturns(:)), 'SCS:NonFiniteReturns', ...
        'Loaded returns contain non-finite values.');
    assert(all(isfinite(market)), 'SCS:NonFiniteMarket', ...
        'Loaded market return contains non-finite values.');

    firstDate = datestr(dates(1), 'yyyy-mm-dd');
    lastDate = datestr(dates(end), 'yyyy-mm-dd');
    if compareMonthOnly
        assert(strcmp(firstDate(1:7), expectedStart(1:7)), ...
            'SCS:UnexpectedStartDate', 'Expected first month %s, found %s.', ...
            expectedStart(1:7), firstDate(1:7));
        assert(strcmp(lastDate(1:7), expectedEnd(1:7)), ...
            'SCS:UnexpectedEndDate', 'Expected last month %s, found %s.', ...
            expectedEnd(1:7), lastDate(1:7));
    else
        assert(strcmp(firstDate, expectedStart), 'SCS:UnexpectedStartDate', ...
            'Expected first date %s, found %s.', expectedStart, firstDate);
        assert(strcmp(lastDate, expectedEnd), 'SCS:UnexpectedEndDate', ...
            'Expected last date %s, found %s.', expectedEnd, lastDate);
    end

    summary = struct();
    summary.rows = numel(dates);
    summary.assets = size(returns, 2);
    summary.first_date = firstDate;
    summary.last_date = lastDate;
    nonfiniteReturns = ~isfinite(returns);
    summary.nonfinite_return_count = sum(nonfiniteReturns(:));
    summary.nonfinite_market_count = sum(~isfinite(market));
    summary.labels = labels;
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


function environment = matlab_environment()
    environment.version = version;
    environment.release = version('-release');
    environment.computer = computer;
    products = ver;
    environment.products = arrayfun(@(item) struct( ...
        'name', item.Name, 'version', item.Version, 'release', item.Release), ...
        products);
end


function commit = current_git_commit(repoRoot)
    command = sprintf('git -C "%s" rev-parse HEAD', repoRoot);
    [status, output] = system(command);
    assert(status == 0, 'SCS:GitCommitUnavailable', ...
        'Unable to determine the current Git commit.');
    commit = strtrim(output);
end


function declaration = first_function_declaration(path)
    contents = fileread(path);
    match = regexp(contents, '^\s*function[^\r\n]*', 'match', 'once');
    assert(~isempty(match), 'SCS:MissingFunctionDeclaration', ...
        'No top-level function declaration found in %s.', path);
    declaration = strtrim(match);
end


function write_json(path, value)
    encoded = jsonencode(value);
    fileID = fopen(path, 'w');
    assert(fileID >= 0, 'SCS:ManifestWriteFailure', ...
        'Unable to open output manifest: %s', path);
    cleanupFile = onCleanup(@() fclose(fileID)); %#ok<NASGU>
    fprintf(fileID, '%s\n', encoded);
end
