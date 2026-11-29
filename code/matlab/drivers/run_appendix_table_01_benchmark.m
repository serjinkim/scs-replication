function report = run_appendix_table_01_benchmark(repoRoot)
%RUN_APPENDIX_TABLE_01_BENCHMARK Verify published anomaly mean returns.
%
% Uses the frozen author daily anomaly input and loader. It writes only
% aggregate portfolio statistics and verification results.

    if nargin < 1 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);
    startedAt = utc_timestamp();
    timer = tic;
    configPath = fullfile(repoRoot, 'code', 'config', ...
        'published_appendix_table_01.json');
    config = jsondecode(fileread(configPath));

    authorRoot = fullfile(repoRoot, 'scs-og-code');
    inputPath = fullfile(authorRoot, 'Data', 'Instruments', ...
        'managed_portfolios_anom_d_50.csv');
    addpath(authorRoot, '-begin');
    cleanupPath = onCleanup(@() rmpath(authorRoot)); %#ok<NASGU>

    [dates, returns, market, labels] = load_managed_portfolios( ...
        inputPath, true, 0.2, {'rX_', 'r2_', 'r3_'});
    anomalyConfig = jsondecode(fileread(fullfile(repoRoot, 'code', ...
        'config', 'characteristics', 'anomalies.json')));
    expectedLabels = {anomalyConfig.signals.author_return_column};
    validate_inputs(dates, returns, market, labels, expectedLabels, config);

    cutoff = datenum(config.cutoff_date, 'yyyy-mm-dd');
    pre = dates < cutoff;
    post = dates >= cutoff;
    annualization = config.annualization_factor * 100;
    observed = struct();
    observed.full_sample = mean(returns, 1) * annualization;
    observed.pre_2005 = mean(returns(pre, :), 1) * annualization;
    observed.post_2005 = mean(returns(post, :), 1) * annualization;

    verification = compare_to_published(observed, config);
    verification.input_pass = sum(pre) == config.expected_input.pre_2005_rows ...
        && sum(post) == config.expected_input.post_2005_rows;
    verification.pass = verification.pass && verification.input_pass;
    verification.target_id = config.target_id;
    verification.source = config.source;
    verification.git_commit = current_git_commit(repoRoot);
    verification.author_release_sha256 = author_release_sha256(repoRoot);

    report = struct();
    report.schema_version = 1;
    report.target_id = config.target_id;
    report.git_commit = verification.git_commit;
    report.author_release_sha256 = verification.author_release_sha256;
    report.environment = matlab_environment();
    report.started_at_utc = startedAt;
    report.input = struct( ...
        'rows', numel(dates), ...
        'pre_2005_rows', sum(pre), ...
        'post_2005_rows', sum(post), ...
        'first_date', datestr(dates(1), 'yyyy-mm-dd'), ...
        'last_date', datestr(dates(end), 'yyyy-mm-dd'), ...
        'factor_labels', {reshape(labels, 1, [])});
    report.annualization_factor = config.annualization_factor;
    report.annualized_percent = observed;
    report.runtime_seconds = toc(timer);
    report.completed_at_utc = utc_timestamp();

    outputDirectory = fullfile(repoRoot, 'results', 'appendix', 'table_01');
    if ~isfolder(outputDirectory)
        mkdir(outputDirectory);
    end
    write_json(fullfile(outputDirectory, 'data.json'), report);
    write_json(fullfile(outputDirectory, 'verification.json'), verification);
    write_csv(fullfile(outputDirectory, 'table.csv'), labels, ...
        observed, config.columns, verification.columns);

    if verification.pass
        fprintf('Appendix Table 1 verification: PASS\n');
    else
        error('SCS:AppendixTable01Mismatch', ...
            'Appendix Table 1 verification: FAIL');
    end
end


function validate_inputs(dates, returns, market, labels, expectedLabels, config)
    expected = config.expected_input;
    assert(numel(dates) == expected.rows, 'SCS:UnexpectedRowCount', ...
        'Expected %d complete daily rows, found %d.', ...
        expected.rows, numel(dates));
    assert(size(returns, 1) == numel(dates), 'SCS:ReturnDateMismatch', ...
        'Return rows do not match dates.');
    assert(size(returns, 2) == config.expected_row_count, ...
        'SCS:UnexpectedFactorCount', 'Expected %d factors, found %d.', ...
        config.expected_row_count, size(returns, 2));
    assert(numel(market) == numel(dates), 'SCS:MarketDateMismatch', ...
        'Market rows do not match dates.');
    assert(all(diff(dates) > 0), 'SCS:NonUniqueDates', ...
        'Dates must be strictly increasing and unique.');
    assert(all(isfinite(returns(:))) && all(isfinite(market)), ...
        'SCS:NonFiniteInput', 'The complete author input must be finite.');
    assert(strcmp(datestr(dates(1), 'yyyy-mm-dd'), expected.first_date), ...
        'SCS:UnexpectedStartDate', 'Unexpected first complete date.');
    assert(strcmp(datestr(dates(end), 'yyyy-mm-dd'), expected.last_date), ...
        'SCS:UnexpectedEndDate', 'Unexpected last complete date.');
    assert(isequal(reshape(labels, 1, []), reshape(expectedLabels, 1, [])), ...
        'SCS:UnexpectedFactorOrder', ...
        'Author input factor order does not match the frozen specification.');
end


function verification = compare_to_published(observed, config)
    names = fieldnames(config.columns);
    verification = struct();
    verification.verification_version = 1;
    verification.published_decimals = config.published_decimals;
    verification.comparison_half_width = config.comparison_half_width;
    verification.columns = struct();
    pass = true;
    for i = 1:numel(names)
        name = names{i};
        published = reshape(config.columns.(name), 1, []);
        actual = reshape(observed.(name), 1, []);
        error = abs(actual - published);
        columnPass = error <= config.comparison_half_width;
        verification.columns.(name) = struct( ...
            'pass', all(columnPass), ...
            'max_absolute_error', max(error), ...
            'row_pass', columnPass);
        pass = pass && all(columnPass);
    end
    verification.pass = pass;
end


function write_csv(path, labels, observed, published, checks)
    rowNumber = (1:numel(labels))';
    factorId = reshape(labels, [], 1);
    output = table(rowNumber, factorId, ...
        reshape(observed.full_sample, [], 1), ...
        reshape(published.full_sample, [], 1), ...
        reshape(checks.full_sample.row_pass, [], 1), ...
        reshape(observed.pre_2005, [], 1), ...
        reshape(published.pre_2005, [], 1), ...
        reshape(checks.pre_2005.row_pass, [], 1), ...
        reshape(observed.post_2005, [], 1), ...
        reshape(published.post_2005, [], 1), ...
        reshape(checks.post_2005.row_pass, [], 1), ...
        'VariableNames', {'row', 'factor_id', ...
        'observed_full_sample', 'published_full_sample', 'full_sample_pass', ...
        'observed_pre_2005', 'published_pre_2005', 'pre_2005_pass', ...
        'observed_post_2005', 'published_post_2005', 'post_2005_pass'});
    writetable(output, path);
end


function value = author_release_sha256(repoRoot)
    manifest = jsondecode(fileread(fullfile(repoRoot, 'data', 'manifests', ...
        'author_release_checksums.json')));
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
    encoded = jsonencode(value);
    fileID = fopen(path, 'w');
    assert(fileID >= 0, 'SCS:ResultWriteFailure', ...
        'Unable to open output file: %s', path);
    cleanupFile = onCleanup(@() fclose(fileID)); %#ok<NASGU>
    fprintf(fileID, '%s\n', encoded);
end
