function report = scs_prepare_ff25_inputs(ff25Path, factorPath, outputRoot, config)
%SCS_PREPARE_FF25_INPUTS Convert current Ken French files to loader format.

    ff25 = scs_read_ken_french_table(ff25Path, 'daily', ...
        {'SMALL LoBM', 'BIG HiBM'});
    factors = scs_read_ken_french_table(factorPath, 'daily', ...
        {'Mkt-RF', 'RF'});
    joined = innerjoin(factors(:, {'date', 'mkt_rf', 'rf'}), ff25, ...
        'Keys', 'date');
    portfolioNames = setdiff(ff25.Properties.VariableNames, {'date'}, 'stable');
    excess = joined{:, portfolioNames} / 100 - joined.rf / 100;
    rme = joined.mkt_rf / 100;
    reEw = zeros(size(rme));
    paperEnd = datetime(config.paper_end, 'InputFormat', 'yyyy-MM-dd');
    write_ff25(fullfile(outputRoot, 'managed_portfolios_ff25_d_paper.csv'), ...
        joined.date <= paperEnd, joined.date, rme, reEw, excess, portfolioNames);
    write_ff25(fullfile(outputRoot, ...
        'managed_portfolios_ff25_d_frozen_extended.csv'), ...
        true(height(joined), 1), joined.date, rme, reEw, excess, portfolioNames);
    write_ff25(fullfile(outputRoot, ...
        'managed_portfolios_ff25_d_combined.csv'), ...
        true(height(joined), 1), joined.date, rme, reEw, excess, portfolioNames);
    report.first_date = char(string(min(joined.date), 'yyyy-MM-dd'));
    report.last_date = char(string(max(joined.date), 'yyyy-MM-dd'));
    report.assets = numel(portfolioNames);
end


function write_ff25(path, keep, dates, rme, reEw, excess, names)
    dates = dates(keep);
    values = [rme(keep), reEw(keep), excess(keep, :)];
    outputNames = [{'rme', 're_ew'}, reshape(cellstr(string(names)), 1, [])];
    outputNames = matlab.lang.makeUniqueStrings(matlab.lang.makeValidName( ...
        outputNames, 'ReplacementStyle', 'underscore'));
    data = array2table(values, 'VariableNames', outputNames);
    data = addvars(data, string(dates, 'MM/dd/yyyy'), 'Before', 1, ...
        'NewVariableNames', 'date');
    writetable(data, path);
end
