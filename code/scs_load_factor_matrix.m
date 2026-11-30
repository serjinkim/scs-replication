function [dates, values] = scs_load_factor_matrix(ff5Path, momentumPath)
%SCS_LOAD_FACTOR_MATRIX Load SMB, HML, MOM, RMW, and CMA in decimals.

    ff5 = read_factor_file(ff5Path, {'Mkt-RF', 'SMB', 'HML', ...
        'RMW', 'CMA', 'RF'});
    momentum = read_factor_file(momentumPath, {'Mom'});
    joined = innerjoin(ff5, momentum, 'Keys', 'date');
    joined = sortrows(joined, 'date');
    dates = datenum(joined.date);
    values = joined{:, {'smb', 'hml', 'mom', 'rmw', 'cma'}} / 100;
    assert(all(diff(dates) > 0), 'SCS:NonUniqueFactorDates', ...
        'Benchmark factor dates must be unique and increasing.');
    assert(all(isfinite(values), 'all'), 'SCS:IncompleteBenchmarkFactors', ...
        'Benchmark factor returns contain a missing/nonfinite value.');
end


function data = read_factor_file(path, expected)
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
