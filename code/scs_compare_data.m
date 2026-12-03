function comparison = scs_compare_data(repoRoot, inputRoot, outputPath)
% Compare printed appendix means, the authors' data and our rebuilt data.
%
% For every FF25, anomaly, and WFR portfolio: annualized mean return (%) in
% the full paper sample, before 2005, and from 2005 (Online Appendix Tables
% 1-2), and the daily correlation between the author and rebuilt series.
% With inputRoot = '' only the authors' data are compared to the printed
% values.

    printed = readtable(fullfile(repoRoot, 'code', ...
        'published_appendix_means.csv'), 'TextType', 'string');
    authorData = fullfile(repoRoot, 'scs-og-code', 'Data');
    paperEnd = datetime(2017, 12, 31);

    % 50 anomalies: the author file uses the same column names as ours.
    author = load_returns(fullfile(authorData, 'Instruments', ...
        'managed_portfolios_anom_d_50.csv'), datetime(1973, 11, 1), paperEnd);
    ours = load_ours(inputRoot, 'anomaly50');
    names = printed.factor(printed.dataset == "anomaly50");
    anomalies = compare_set('anomaly50', names, printed, author, ours);

    % 80 WFR portfolios: no author data were released.
    ours = load_ours(inputRoot, 'wfr80');
    names = printed.factor(printed.dataset == "wfr80");
    wfr = compare_set('wfr80', names, printed, [], ours);

    % FF25: author's Ken French vintage vs the current one, in excess of RF.
    addpath(fullfile(repoRoot, 'scs-og-code'));
    [dates, returns, ~, ~, labels] = scs_load_ff25([authorData filesep], true, ...
        0, datenum(paperEnd));
    author = struct('dates', datetime(dates, 'ConvertFrom', 'datenum'), ...
        'returns', returns, 'names', {string(labels)});
    ours = load_ours(inputRoot, 'ff25');
    if ~isempty(ours)
        author.names = ours.names;  % same 25 portfolios in the same order
    end
    ff25 = compare_set('ff25', author.names, printed, author, ours);

    comparison = [ff25; anomalies; wfr];
    writetable(comparison, outputPath);
end


function data = load_ours(inputRoot, id)
    data = [];
    path = fullfile(char(inputRoot), ['managed_portfolios_' id '_d_paper.csv']);
    if ~isempty(inputRoot) && isfile(path)
        data = load_returns(path, datetime(1900, 1, 1), datetime(2017, 12, 31));
    end
end


function data = load_returns(path, startDate, endDate)
    raw = scs_read_table(path, {});
    raw.date = scs_parse_date(raw.date, path);
    names = setdiff(raw.Properties.VariableNames, ...
        {'date', 'rme', 're_ew'}, 'stable');
    returns = raw{:, names};
    keep = raw.date >= startDate & raw.date <= endDate ...
        & all(isfinite(returns), 2);
    data = struct('dates', raw.date(keep), 'returns', returns(keep, :), ...
        'names', {string(names)});
end


function t = compare_set(id, names, printed, author, ours)
    names = string(names(:));
    n = numel(names);
    t = table(repmat(string(id), n, 1), names, ...
        'VariableNames', {'dataset', 'factor'});
    published = printed(printed.dataset == id, :);
    [found, row] = ismember(names, published.factor);
    for column = ["full", "pre2005", "post2005"]
        value = nan(n, 1);
        value(found) = published.(column)(row(found));
        t.("printed_" + column) = value;
    end
    t = add_means(t, author, "author");
    t = add_means(t, ours, "ours");

    correlation = nan(n, 1);
    if ~isempty(author) && ~isempty(ours)
        [~, ia, io] = intersect(author.dates, ours.dates);
        [~, ka] = ismember(names, author.names);
        [~, ko] = ismember(names, ours.names);
        for i = find(ka > 0 & ko > 0)'
            c = corrcoef(author.returns(ia, ka(i)), ours.returns(io, ko(i)));
            correlation(i) = c(1, 2);
        end
    end
    t.author_ours_daily_corr = correlation;
end


function t = add_means(t, data, prefix)
    value = nan(height(t), 3);
    if ~isempty(data)
        pre = data.dates < datetime(2005, 1, 1);
        means = 252 * 100 * [mean(data.returns, 1); ...
            mean(data.returns(pre, :), 1); mean(data.returns(~pre, :), 1)]';
        [found, column] = ismember(t.factor, data.names);
        value(found, :) = means(column(found), :);
    end
    t.(prefix + "_full") = value(:, 1);
    t.(prefix + "_pre2005") = value(:, 2);
    t.(prefix + "_post2005") = value(:, 3);
end
