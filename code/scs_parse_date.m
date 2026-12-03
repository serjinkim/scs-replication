function values = scs_parse_date(values, label)
% Parse WRDS / Ken French dates (tries a few fixed formats).

    if nargin < 2
        label = 'date';
    end
    if isdatetime(values)
        values.TimeZone = '';
        return
    end
    textValues = strtrim(string(values));  % numeric yyyymmdd dates included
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
            % try the next format
        end
    end
    bad = isnat(parsed) & ~ismissing(textValues) & textValues ~= "";
    if any(bad)
        example = textValues(find(bad, 1));
        error('could not parse %s value %s', label, example);
    end
    values = parsed;
end
