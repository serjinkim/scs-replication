function scs_require_columns(data, requiredColumns, label)
%SCS_REQUIRE_COLUMNS Fail with an actionable schema mismatch.

    if nargin < 3
        label = 'table';
    end
    requiredColumns = cellstr(string(requiredColumns));
    requiredColumns = matlab.lang.makeValidName(lower(requiredColumns), ...
        'ReplacementStyle', 'underscore');
    missing = setdiff(requiredColumns, data.Properties.VariableNames, ...
        'stable');
    if ~isempty(missing)
        error('SCS:MissingColumns', '%s is missing required columns: %s', ...
            label, strjoin(missing, ', '));
    end
end
