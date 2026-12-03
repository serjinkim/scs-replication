function [dates, values] = scs_load_factor_matrix(ff5Path, momentumPath)
% Load daily SMB, HML, MOM, RMW, CMA (in decimals) from the FF5 and
% momentum files.

    ff5 = read_factor_file(ff5Path, {'Mkt-RF', 'SMB', 'HML', ...
        'RMW', 'CMA', 'RF'});
    momentum = read_factor_file(momentumPath, {'Mom'});
    joined = innerjoin(ff5, momentum, 'Keys', 'date');
    joined = sortrows(joined, 'date');
    dates = datenum(joined.date);
    values = joined{:, {'smb', 'hml', 'mom', 'rmw', 'cma'}} / 100;
    assert(all(diff(dates) > 0), 'factor dates not unique/increasing');
    assert(all(isfinite(values), 'all'), 'missing/nonfinite factor return');
end


function data = read_factor_file(path, expected)
% CSV with date and factor columns; otherwise read as a raw Ken French file
    try
        data = scs_read_table(path, {});
        if ~ismember('date', data.Properties.VariableNames)
            error('missing date');
        end
        normalizedExpected = matlab.lang.makeValidName(lower(expected), ...
            'ReplacementStyle', 'underscore');
        if ~all(ismember(normalizedExpected, data.Properties.VariableNames))
            error('missing factors');
        end
        data.date = scs_parse_date(data.date, 'factor date');
        data = data(:, [{'date'}, ...
            reshape(cellstr(string(normalizedExpected)), 1, [])]);
    catch
        data = scs_read_ken_french_table(path, 'daily', expected);
    end
end
