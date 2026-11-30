function summary = scs_compare_author_inputs(repoRoot, inputRoot, outputRoot)
%SCS_COMPARE_AUTHOR_INPUTS Compare rebuilt anomaly returns with the release.

    authorPath = fullfile(repoRoot, 'scs-og-code', 'Data', 'Instruments', ...
        'managed_portfolios_anom_d_50.csv');
    scratchPath = fullfile(inputRoot, ...
        'managed_portfolios_anomaly50_d_paper.csv');
    author = scs_read_table(authorPath, {});
    scratch = scs_read_table(scratchPath, {});
    scs_require_columns(author, {'date'}, 'author anomaly input');
    scs_require_columns(scratch, {'date'}, 'rebuilt anomaly input');
    author.date = scs_parse_date(author.date, 'author anomaly date');
    scratch.date = scs_parse_date(scratch.date, 'rebuilt anomaly date');
    assert(numel(unique(author.date)) == height(author), ...
        'SCS:DuplicateAuthorDate', 'Author anomaly input has duplicate dates.');
    assert(numel(unique(scratch.date)) == height(scratch), ...
        'SCS:DuplicateScratchDate', ...
        'Rebuilt anomaly input has duplicate dates.');

    authorFactors = author.Properties.VariableNames( ...
        startsWith(author.Properties.VariableNames, 'r_'));
    scratchFactors = scratch.Properties.VariableNames( ...
        startsWith(scratch.Properties.VariableNames, 'r_'));
    factorNames = intersect(authorFactors, scratchFactors, 'stable');
    assert(numel(factorNames) == 50, 'SCS:InputAuditFactorCount', ...
        'Expected 50 common anomaly factors, found %d.', numel(factorNames));
    [dates, authorRows, scratchRows] = intersect( ...
        author.date, scratch.date, 'stable');
    assert(~isempty(dates), 'SCS:InputAuditNoOverlap', ...
        'Author and rebuilt anomaly inputs have no overlapping dates.');
    authorValues = author{authorRows, factorNames};
    scratchValues = scratch{scratchRows, factorNames};

    count = numel(factorNames);
    correlation = nan(count, 1);
    rmse = nan(count, 1);
    authorMean = nan(count, 1);
    scratchMean = nan(count, 1);
    volatilityRatio = nan(count, 1);
    for i = 1:count
        valid = isfinite(authorValues(:, i)) & isfinite(scratchValues(:, i));
        assert(sum(valid) > 1, 'SCS:InputAuditInsufficientOverlap', ...
            'Factor %s has insufficient overlapping observations.', ...
            factorNames{i});
        a = authorValues(valid, i);
        s = scratchValues(valid, i);
        correlation(i) = corr(a, s);
        rmse(i) = sqrt(mean((s - a) .^ 2));
        authorMean(i) = mean(a) * 252 * 100;
        scratchMean(i) = mean(s) * 252 * 100;
        volatilityRatio(i) = std(s) / std(a);
    end
    comparison = table(string(factorNames(:)), correlation, rmse, ...
        authorMean, scratchMean, volatilityRatio, ...
        'VariableNames', {'factor', 'daily_correlation', 'daily_rmse', ...
        'author_annualized_mean_pct', 'scratch_annualized_mean_pct', ...
        'scratch_to_author_volatility'});
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    writetable(comparison, fullfile(outputRoot, ...
        'anomaly50_daily_comparison.csv'));

    summary = struct();
    summary.overlap_start = char(string(min(dates), 'yyyy-MM-dd'));
    summary.overlap_end = char(string(max(dates), 'yyyy-MM-dd'));
    summary.overlap_days = numel(dates);
    summary.factor_count = count;
    summary.median_daily_correlation = median(correlation, 'omitnan');
    summary.minimum_daily_correlation = min(correlation);
    summary.median_absolute_annualized_mean_difference_pct = median( ...
        abs(scratchMean - authorMean), 'omitnan');
    scs_write_json(fullfile(outputRoot, ...
        'anomaly50_daily_comparison_summary.json'), summary);
end
