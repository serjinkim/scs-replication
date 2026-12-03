function scs_require_columns(data, requiredColumns, label)
% Error if the table is missing any of the given columns.

    if nargin < 3
        label = 'table';
    end
    requiredColumns = cellstr(string(requiredColumns));
    requiredColumns = matlab.lang.makeValidName(lower(requiredColumns), ...
        'ReplacementStyle', 'underscore');
    missing = setdiff(requiredColumns, data.Properties.VariableNames, ...
        'stable');
    if ~isempty(missing)
        error('%s: missing columns %s', label, strjoin(missing, ', '));
    end
end
