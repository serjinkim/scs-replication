function summary = run_author_l1l2_repeatability(caseId, repoRoot)
%RUN_AUTHOR_L1L2_REPEATABILITY Compare two patched-author L1/L2 runs.

    if nargin < 1 || isempty(caseId)
        caseId = 'anomaly50_daily_l1l2_raw';
    end
    if nargin < 2 || isempty(repoRoot)
        repoRoot = pwd;
    end
    repoRoot = canonical_directory(repoRoot);

    driverRoot = fullfile(repoRoot, 'code', 'matlab', 'drivers');
    addpath(driverRoot, '-begin');
    cleanupPath = onCleanup(@() rmpath(driverRoot)); %#ok<NASGU>

    first = run_author_l1l2_benchmark(caseId, repoRoot);
    second = run_author_l1l2_benchmark(caseId, repoRoot, '');
    tolerances = jsondecode(fileread(fullfile(repoRoot, 'code', ...
        'config', 'tolerances.json')));
    absoluteTolerance = ...
        tolerances.author_benchmark_repeatability.absolute;
    relativeTolerance = ...
        tolerances.author_benchmark_repeatability.relative;

    exactPass = strcmp(first.case_id, second.case_id) && ...
        strcmp(first.result_status, second.result_status) && ...
        strcmp(first.git_commit, second.git_commit) && ...
        strcmp(first.author_release_sha256, ...
            second.author_release_sha256) && ...
        strcmp(first.compatibility_patch.source_sha256, ...
            second.compatibility_patch.source_sha256) && ...
        strcmp(first.compatibility_patch.output_sha256, ...
            second.compatibility_patch.output_sha256) && ...
        isequaln(first.config, second.config) && ...
        isequaln(first.input, second.input) && ...
        same_structure(first.result, second.result);

    firstValues = flatten_numeric(first.result);
    secondValues = flatten_numeric(second.result);
    [numericPass, maxAbsoluteDifference, maxRelativeDifference] = ...
        compare_numeric(firstValues, secondValues, absoluteTolerance, ...
        relativeTolerance);

    summary = struct();
    summary.schema_version = 1;
    summary.case_id = first.case_id;
    summary.result_status = first.result_status;
    summary.git_commit = first.git_commit;
    summary.author_release_sha256 = first.author_release_sha256;
    summary.compatibility_source_sha256 = ...
        first.compatibility_patch.source_sha256;
    summary.compatibility_output_sha256 = ...
        first.compatibility_patch.output_sha256;
    summary.absolute_tolerance = absoluteTolerance;
    summary.relative_tolerance = relativeTolerance;
    summary.exact_fields_and_shapes_pass = exactPass;
    summary.numeric_fields_pass = numericPass;
    summary.numeric_value_count = numel(firstValues);
    summary.max_absolute_difference = maxAbsoluteDifference;
    summary.max_relative_difference = maxRelativeDifference;
    summary.first_runtime_seconds = first.runtime_seconds;
    summary.second_runtime_seconds = second.runtime_seconds;
    summary.pass = exactPass && numericPass;

    outputPath = fullfile(repoRoot, 'results', 'author_benchmark', ...
        [char(caseId) '_repeatability.json']);
    write_json(outputPath, summary);
    fprintf('Patched author L1/L2 repeatability result written to %s\n', ...
        outputPath);
    assert(summary.pass, 'SCS:AuthorL1L2BenchmarkNotRepeatable', ...
        'The two patched-author runs differ beyond frozen tolerances.');
end


function pass = same_structure(first, second)
    if ~strcmp(class(first), class(second)) || ...
            ~isequal(size(first), size(second))
        pass = false;
        return
    end
    if isstruct(first)
        firstFields = sort(fieldnames(first));
        secondFields = sort(fieldnames(second));
        if ~isequal(firstFields, secondFields)
            pass = false;
            return
        end
        pass = true;
        for item = 1:numel(first)
            for field = 1:numel(firstFields)
                name = firstFields{field};
                if ~same_structure(first(item).(name), second(item).(name))
                    pass = false;
                    return
                end
            end
        end
    elseif iscell(first)
        pass = true;
        for item = 1:numel(first)
            if ~same_structure(first{item}, second{item})
                pass = false;
                return
            end
        end
    elseif isnumeric(first) || islogical(first)
        pass = true;
    else
        pass = isequaln(first, second);
    end
end


function values = flatten_numeric(value)
    if isnumeric(value) || islogical(value)
        values = double(value(:));
        return
    end
    values = [];
    if isstruct(value)
        fields = sort(fieldnames(value));
        for item = 1:numel(value)
            for field = 1:numel(fields)
                values = [values; flatten_numeric( ...
                    value(item).(fields{field}))]; %#ok<AGROW>
            end
        end
    elseif iscell(value)
        for item = 1:numel(value)
            values = [values; flatten_numeric(value{item})]; %#ok<AGROW>
        end
    end
end


function [pass, maxAbsolute, maxRelative] = compare_numeric( ...
        first, second, absoluteTolerance, relativeTolerance)
    assert(isequal(size(first), size(second)), 'SCS:ResultShapeMismatch', ...
        'Benchmark numeric result shapes differ.');
    assert(all(isfinite(first)) && all(isfinite(second)), ...
        'SCS:NonFiniteRepeatabilityResult', ...
        'Repeatability inputs contain non-finite numeric values.');
    differences = abs(first - second);
    scale = max(abs(first), abs(second));
    allowed = absoluteTolerance + relativeTolerance .* scale;
    pass = all(differences <= allowed);
    if isempty(differences)
        maxAbsolute = 0;
        maxRelative = 0;
    else
        maxAbsolute = max(differences);
        denominator = max(scale, realmin('double'));
        maxRelative = max(differences ./ denominator);
    end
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
