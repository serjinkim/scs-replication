function data = scs_read_table(path, requiredColumns)
%SCS_READ_TABLE Read CSV/CSV.GZ input and normalize column identifiers.

    path = char(path);
    assert(isfile(path), 'SCS:MissingInput', 'Input does not exist: %s', path);
    try
        options = detectImportOptions(path, 'FileType', 'text', ...
            'VariableNamingRule', 'preserve');
        if nargin >= 2 && ~isempty(requiredColumns)
            sourceNames = options.VariableNames;
            normalizedSource = normalize_names(sourceNames);
            normalizedRequired = normalize_names(cellstr(string(requiredColumns)));
            [found, sourceIndex] = ismember(normalizedRequired, ...
                normalizedSource);
            if ~all(found)
                missing = normalizedRequired(~found);
                error('SCS:MissingColumns', ...
                    '%s is missing required columns: %s', ...
                    path, strjoin(missing, ', '));
            end
            options.SelectedVariableNames = sourceNames(sourceIndex);
        end
        data = readtable(path, options);
    catch exception
        error('SCS:InputReadFailure', ...
            ['Unable to read %s. MATLAB must support direct CSV.GZ reading; ' ...
             'otherwise decompress this one file without altering its contents.\n%s'], ...
            path, exception.message);
    end

    names = data.Properties.VariableNames;
    normalized = normalize_names(names);
    data.Properties.VariableNames = normalized;

    if nargin >= 2 && ~isempty(requiredColumns)
        scs_require_columns(data, requiredColumns, path);
    end
end


function normalized = normalize_names(names)
    normalized = matlab.lang.makeUniqueStrings( ...
        matlab.lang.makeValidName(lower(strtrim(names)), ...
        'ReplacementStyle', 'underscore'));
end
