function values = scs_parse_date(values, label)
%SCS_PARSE_DATE Parse WRDS/Ken French date values without guessing silently.

    if nargin < 2
        label = 'date';
    end
    if isdatetime(values)
        values.TimeZone = '';
        return
    end
    if isnumeric(values)
        textValues = string(values);
    else
        textValues = string(values);
    end
    textValues = strtrim(textValues);
    formats = {'yyyy-MM-dd', 'MM/dd/yyyy', 'yyyyMMdd', 'yyyyMM', ...
        'yyyy/MM/dd', 'MM/yyyy'};
    parsed = NaT(size(textValues));
    for i = 1:numel(formats)
        remaining = isnat(parsed) & ~ismissing(textValues) & textValues ~= "";
        if ~any(remaining)
            break
        end
        try
            candidate = datetime(textValues(remaining), ...
                'InputFormat', formats{i});
            parsed(remaining) = candidate;
        catch
            % Try the next declared format.
        end
    end
    bad = isnat(parsed) & ~ismissing(textValues) & textValues ~= "";
    if any(bad)
        example = textValues(find(bad, 1));
        error('SCS:UnparsedDate', ...
            'Could not parse %s value %s using a declared date format.', ...
            label, example);
    end
    values = parsed;
end
