function values = scs_parse_numeric(values, label)
% Convert a text column to numbers; blanks, '.', NA become NaN.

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
    assert(~any(bad), '%s: nonnumeric value %s', label, text(find(bad, 1)));
    values(missing) = nan;
end
