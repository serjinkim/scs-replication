function summary = run_author_l2_repeatability(caseId, repoRoot)
%RUN_AUTHOR_L2_REPEATABILITY Run and compare two author L2 benchmarks.

    if nargin < 1 || isempty(caseId)
        caseId = 'ff25_daily_l2';
    end
    if nargin < 2 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);

    driverRoot = fullfile(repoRoot, 'code', 'matlab', 'drivers');
    addpath(driverRoot, '-begin');
    cleanupPath = onCleanup(@() rmpath(driverRoot)); %#ok<NASGU>

    first = run_author_l2_benchmark(caseId, repoRoot);
    second = run_author_l2_benchmark(caseId, repoRoot, '');
    tolerances = jsondecode(fileread(fullfile(repoRoot, 'code', ...
        'config', 'tolerances.json')));
    absoluteTolerance = ...
        tolerances.author_benchmark_repeatability.absolute;
    relativeTolerance = ...
        tolerances.author_benchmark_repeatability.relative;

    exactPass = strcmp(first.case_id, second.case_id) && ...
        strcmp(first.git_commit, second.git_commit) && ...
        isequal(first.input.rows, second.input.rows) && ...
        isequal(first.input.assets, second.input.assets) && ...
        strcmp(first.input.first_date, second.input.first_date) && ...
        strcmp(first.input.last_date, second.input.last_date) && ...
        isequal(first.input.labels, second.input.labels) && ...
        isequal(first.result.selected_grid_index, ...
            second.result.selected_grid_index);

    firstValues = numeric_result(first.result);
    secondValues = numeric_result(second.result);
    [numericPass, maxAbsoluteDifference, maxRelativeDifference] = ...
        compare_numeric(firstValues, secondValues, absoluteTolerance, ...
        relativeTolerance);

    summary = struct();
    summary.schema_version = 1;
    summary.case_id = first.case_id;
    summary.git_commit = first.git_commit;
    summary.author_release_sha256 = first.author_release_sha256;
    summary.absolute_tolerance = absoluteTolerance;
    summary.relative_tolerance = relativeTolerance;
    summary.exact_fields_pass = exactPass;
    summary.numeric_fields_pass = numericPass;
    summary.max_absolute_difference = maxAbsoluteDifference;
    summary.max_relative_difference = maxRelativeDifference;
    summary.first_runtime_seconds = first.runtime_seconds;
    summary.second_runtime_seconds = second.runtime_seconds;
    summary.pass = exactPass && numericPass;

    outputPath = fullfile(repoRoot, 'results', 'author_benchmark', ...
        [char(caseId) '_repeatability.json']);
    write_json(outputPath, summary);
    fprintf('Author L2 repeatability result written to %s\n', outputPath);
    assert(summary.pass, 'SCS:AuthorBenchmarkNotRepeatable', ...
        'The two author benchmark runs differ beyond frozen tolerances.');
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


function values = numeric_result(result)
    values = [result.coefficients_paths(:); ...
        result.objective_in_sample(:); ...
        result.objective_out_of_sample(:); ...
        result.optimal.coefficients(:); ...
        result.optimal.objective; ...
        result.optimal.kappa; ...
        result.optimal.SR];
end


function [pass, maxAbsolute, maxRelative] = compare_numeric( ...
        first, second, absoluteTolerance, relativeTolerance)
    assert(isequal(size(first), size(second)), 'SCS:ResultShapeMismatch', ...
        'Benchmark numeric result shapes differ.');
    differences = abs(first - second);
    scale = max(abs(first), abs(second));
    allowed = absoluteTolerance + relativeTolerance .* scale;
    pass = all(differences <= allowed);
    maxAbsolute = max(differences);
    denominator = max(scale, realmin('double'));
    maxRelative = max(differences ./ denominator);
end


function write_json(path, value)
    directory = fileparts(path);
    if ~isfolder(directory)
        mkdir(directory);
    end
    encoded = jsonencode(value);
    fileID = fopen(path, 'w');
    assert(fileID >= 0, 'SCS:ResultWriteFailure', ...
        'Unable to open validation output: %s', path);
    cleanupFile = onCleanup(@() fclose(fileID)); %#ok<NASGU>
    fprintf(fileID, '%s\n', encoded);
end
