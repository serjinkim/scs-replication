function values = scs_parse_numeric(values, label)
%SCS_PARSE_NUMERIC Convert a numeric-looking input column without guessing.

    if nargin < 2
        label = 'numeric field';
    end
    if isnumeric(values) || islogical(values)
        values = double(values);
        return
    end
    text = strtrim(string(values));
    missing = ismissing(text) | text == "" | text == "." ...
        | upper(text) == "NA" | upper(text) == "N/A";
    text = erase(text, ",");
    values = str2double(text);
    bad = ~missing & ~isfinite(values);
    assert(~any(bad), 'SCS:NonNumericInput', ...
        '%s contains a nonnumeric value: %s', label, text(find(bad, 1)));
    values(missing) = nan;
end
