function data = scs_read_ken_french_table(path, frequency, expectedColumns)
%SCS_READ_KEN_FRENCH_TABLE Read the first matching numeric table in a CSV.
%
% Ken French downloads contain prose and several tables in one file. This
% reader selects the first contiguous daily or monthly table whose header
% contains every requested column.

    path = char(path);
    frequency = char(frequency);
    expectedColumns = cellstr(string(expectedColumns));
    lines = splitlines(string(fileread(path)));
    headerIndex = [];
    header = {};
    for i = 1:numel(lines)
        candidate = strtrim(split(lines(i), ','));
        normalized = matlab.lang.makeValidName(lower(candidate), ...
            'ReplacementStyle', 'underscore');
        required = matlab.lang.makeValidName(lower(expectedColumns), ...
            'ReplacementStyle', 'underscore');
        if all(ismember(required, normalized))
            headerIndex = i;
            header = cellstr(candidate(:)');
            break
        end
    end
    assert(~isempty(headerIndex), 'SCS:KenFrenchHeaderMissing', ...
        'Could not find the requested table in %s.', path);

    rows = {};
    for i = (headerIndex + 1):numel(lines)
        line = strtrim(lines(i));
        if line == ""
            if ~isempty(rows)
                break
            end
            continue
        end
        cells = strtrim(split(line, ','));
        dateToken = regexprep(cells(1), '[^0-9]', '');
        if strcmp(frequency, 'daily')
            validDate = strlength(dateToken) == 8;
        elseif strcmp(frequency, 'monthly')
            validDate = strlength(dateToken) == 6;
        else
            error('SCS:InvalidFrequency', ...
                'Ken French frequency must be daily or monthly.');
        end
        if ~validDate
            if ~isempty(rows)
                break
            end
            continue
        end
        assert(numel(cells) == numel(header), 'SCS:KenFrenchWidthMismatch', ...
            'Unexpected column count in %s at text line %d.', path, i);
        rows(end + 1, :) = cellstr(cells(:)'); %#ok<AGROW>
    end
    assert(~isempty(rows), 'SCS:KenFrenchTableEmpty', ...
        'No numeric rows were found in %s.', path);

    names = header;
    if isempty(names{1})
        names{1} = 'Date';
    end
    names = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName( ...
        lower(names), 'ReplacementStyle', 'underscore'));
    numeric = str2double(string(rows));
    assert(all(isfinite(numeric(:))), 'SCS:KenFrenchNonNumeric', ...
        'The selected table in %s contains nonnumeric cells.', path);
    numeric(numeric == -99.99 | numeric == -999) = nan;
    assert(all(isfinite(numeric(:, 1))), 'SCS:KenFrenchDateMissing', ...
        'The selected table in %s contains a missing date.', path);
    dateTokens = string(round(numeric(:, 1)));
    if strcmp(frequency, 'daily')
        dates = datetime(dateTokens, 'InputFormat', 'yyyyMMdd');
    else
        dates = dateshift(datetime(dateTokens, ...
            'InputFormat', 'yyyyMM'), 'end', 'month');
    end
    data = array2table(numeric(:, 2:end), 'VariableNames', names(2:end));
    data = addvars(data, dates, 'Before', 1, 'NewVariableNames', 'date');
end
