function report = scs_preflight_inputs(dataRoot, config)
%SCS_PREFLIGHT_INPUTS Resolve and validate every scratch-replication input.

    fileNames = config.file_names;
    fields = fieldnames(fileNames);
    paths = struct();
    errors = {};
    for i = 1:numel(fields)
        id = fields{i};
        try
            paths.(id) = scs_find_input(dataRoot, fileNames.(id));
        catch exception
            paths.(id) = '';
            errors{end + 1} = sprintf('%s: %s', id, exception.message); %#ok<AGROW>
        end
    end

    % Columns needed for Fama-French book equity and short interest.
    requiredColumns = struct( ...
        'compustat_annual', {{'gvkey', 'datadate', 'seq', 'ceq', 'pstk', ...
            'at', 'lt', 'txditc', 'pstkrv', 'pstkl'}}, ...
        'compustat_quarterly', {{'gvkey', 'datadate', 'rdq', 'seqq', ...
            'ceqq', 'pstkq', 'atq', 'ltq', 'txditcq', 'pstkrq'}}, ...
        'short_interest', {config.short_interest.required_columns});
    checked = fieldnames(requiredColumns);
    for i = 1:numel(checked)
        id = checked{i};
        if isempty(paths.(id))
            continue
        end
        try
            options = detectImportOptions(paths.(id), 'FileType', 'text');
            present = lower(options.VariableNames);
            missing = setdiff(lower(requiredColumns.(id)), present);
            assert(isempty(missing), 'SCS:MissingColumns', ...
                'missing columns: %s', strjoin(missing, ', '));
        catch exception
            errors{end + 1} = sprintf('%s: %s', id, exception.message); %#ok<AGROW>
        end
    end

    report = struct();
    report.pass = isempty(errors);
    report.data_root = char(dataRoot);
    report.paths = paths;
    report.errors = errors;
    report.checked_at_utc = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX'));
    if ~report.pass
        error('SCS:PreflightFailed', ...
            'Scratch-input preflight failed:\n- %s', strjoin(errors, '\n- '));
    end
end
