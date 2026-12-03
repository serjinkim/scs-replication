function data = scs_read_table(path, requiredColumns)
% Read a CSV / CSV.GZ file with lowercase column names. If requiredColumns
% is given, read only those and error if any is missing.

    path = char(path);
    assert(isfile(path), 'file not found: %s', path);
    try
        options = detectImportOptions(path, 'FileType', 'text', ...
            'Delimiter', ',', 'VariableNamingRule', 'preserve');
        if nargin >= 2 && ~isempty(requiredColumns)
            sourceNames = options.VariableNames;
            normalizedSource = normalize_names(sourceNames);
            normalizedRequired = normalize_names(cellstr(string(requiredColumns)));
            [found, sourceIndex] = ismember(normalizedRequired, ...
                normalizedSource);
            if ~all(found)
                missing = normalizedRequired(~found);
                error('%s: missing columns %s', ...
                    path, strjoin(missing, ', '));
            end
            options.SelectedVariableNames = sourceNames(sourceIndex);
        end
        data = readtable(path, options);
    catch exception
        error(['could not read %s (if this MATLAB cannot read .csv.gz, ' ...
             'gunzip the file)\n%s'], path, exception.message);
    end

    names = data.Properties.VariableNames;
    normalized = normalize_names(names);
    data.Properties.VariableNames = normalized;

    % numeric columns that are blank in the rows MATLAB samples come in as
    % text; convert back if every nonblank entry is a number
    for i = 1:width(data)
        values = data{:, i};
        if iscellstr(values) || isstring(values)
            text = strtrim(string(values));
            blank = ismissing(text) | text == "" | lower(text) == "nan";
            numbers = str2double(text);
            if any(~blank) && all(isfinite(numbers(~blank)))
                data.(normalized{i}) = numbers;
            end
        end
    end

    if nargin >= 2 && ~isempty(requiredColumns)
        scs_require_columns(data, requiredColumns, path);
    end
end


function normalized = normalize_names(names)
    normalized = matlab.lang.makeUniqueStrings( ...
        matlab.lang.makeValidName(lower(strtrim(names)), ...
        'ReplacementStyle', 'underscore'));
end
