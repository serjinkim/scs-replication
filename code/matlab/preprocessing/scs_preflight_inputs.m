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

    if ~isempty(paths.financial_ratios)
        try
            ratios = scs_read_table(paths.financial_ratios, {'permno', ...
                'public_date', 'be'}); %#ok<NASGU>
        catch exception
            errors{end + 1} = sprintf([ ...
                'financial_ratios: Appendix D.2 requires the WRDS be ' ...
                '(Book Equity) field; no Compustat proxy is permitted. %s'], ...
                exception.message); %#ok<AGROW>
        end
    end

    if ~isempty(paths.short_interest)
        try
            shortInterest = scs_read_table(paths.short_interest, ...
                cellstr(string(config.short_interest.required_columns)));
            shortInterest.short_date = scs_parse_date( ...
                shortInterest.short_date, 'short_date');
            shortInterest.available_date = scs_parse_date( ...
                shortInterest.available_date, 'available_date');
            shortInterest.short_shares = scs_parse_numeric( ...
                shortInterest.short_shares, 'short_shares');
            assert(all(shortInterest.short_shares >= 0 | ...
                ismissing(shortInterest.short_shares)), ...
                'SCS:NegativeShortInterest', ...
                'short_shares contains a negative observation.');
            assert(all(shortInterest.available_date >= ...
                shortInterest.short_date), ...
                'SCS:ShortInterestReleaseBeforePositionDate', ...
                'available_date cannot precede short_date.');
        catch exception
            errors{end + 1} = sprintf('short_interest: %s', ...
                exception.message); %#ok<AGROW>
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
