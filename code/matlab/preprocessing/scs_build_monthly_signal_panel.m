function panel = scs_build_monthly_signal_panel(monthly, annual, quarterly, ...
        ratioPath, shortPath, anomalyConfig, wfrConfig)
%SCS_BUILD_MONTHLY_SIGNAL_PANEL Assemble the 50 and 80 monthly signals.

    monthly = add_formation_values(monthly);
    annualVariables = {'be', 'prof', 'fscore', 'debtiss', 'repurch', ...
        'accruals', 'growth', 'aturnover', 'gmargins', 'inv', 'invcap', ...
        'igrowth', 'sgrowth', 'roaa', 'roea', 'gltnoa', 'noa', 'dvc', ...
        'ib', 'dp', 'at', 'sale'};
    annualSmall = annual(:, [{'permno', 'info_year'}, annualVariables]);
    annualSmall.Properties.VariableNames(3:end) = strcat('a_', ...
        annualSmall.Properties.VariableNames(3:end));
    assert_unique_keys(annualSmall, {'permno', 'info_year'}, 'annual signals');
    panel = outerjoin(monthly, annualSmall, ...
        'Keys', {'permno', 'info_year'}, 'MergeKeys', true, 'Type', 'left');

    panel.value = panel.a_be ./ panel.me_december;
    panel.prof = panel.a_prof;
    panel.divp = panel.a_dvc ./ panel.me_december;
    panel.ep = panel.a_ib ./ panel.me_december;
    panel.cfp = (panel.a_ib + panel.a_dp) ./ panel.me_december;
    panel.lev = panel.a_at ./ panel.me_december;
    panel.sp = panel.a_sale ./ panel.me_december;

    quarterlySmall = quarterly(:, {'permno', 'rdq', 'ibq', 'atq', ...
        'beq', 'sue'});
    quarterlySmall = quarterlySmall(~isnat(quarterlySmall.rdq), :);
    panel.quarterly_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, quarterlySmall, 'quarterly_cutoff', ...
        'rdq', {'ibq', 'atq', 'beq', 'sue'}, 'q_');
    monthKey = 12 * year(panel.date) + month(panel.date);
    meLag1 = scs_group_lag(panel.me, panel.permno, 1, monthKey);
    meLag4 = scs_group_lag(panel.me, panel.permno, 4, monthKey);
    panel.valuem = panel.q_beq ./ meLag1;
    panel.sue = panel.q_sue;
    panel.roe = panel.q_ibq ./ panel.q_beq;
    panel.rome = panel.q_ibq ./ meLag4;
    panel.roa = panel.q_ibq ./ panel.q_atq;

    ratioVariables = cellstr(string(wfrConfig.ratio_characteristics));
    ratios = scs_read_table(ratioPath, [{'permno', 'public_date'}, ...
        reshape(ratioVariables, 1, [])]);
    ratios.permno = double(ratios.permno);
    ratios.public_date = scs_parse_date(ratios.public_date, ...
        'financial-ratio public_date');
    for ratioIndex = 1:numel(ratioVariables)
        ratioName = ratioVariables{ratioIndex};
        ratios.(ratioName) = numeric_ratio(ratios.(ratioName), ratioName);
    end
    assert_unique_keys(ratios, {'permno', 'public_date'}, ...
        'WRDS financial-ratio observations');
    panel.ratio_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, ratios, 'ratio_cutoff', 'public_date', ...
        ratioVariables, 'wfr_');

    shortInterest = scs_read_table(shortPath, ...
        {'permno', 'short_date', 'available_date', 'short_shares'});
    shortInterest.permno = double(shortInterest.permno);
    shortInterest.short_date = scs_parse_date(shortInterest.short_date, ...
        'short_date');
    shortInterest.available_date = scs_parse_date( ...
        shortInterest.available_date, 'available_date');
    shortInterest.short_shares = scs_parse_numeric( ...
        shortInterest.short_shares, 'short_shares');
    assert(all(shortInterest.short_shares >= 0), ...
        'SCS:NegativeShortInterest', ...
        'Short interest must be nonnegative actual shares.');
    assert(all(shortInterest.available_date >= shortInterest.short_date), ...
        'SCS:ShortInterestReleaseBeforePositionDate', ...
        'available_date cannot precede short_date.');
    assert_unique_keys(shortInterest, {'permno', 'available_date'}, ...
        'short-interest observations');
    panel.short_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, shortInterest, 'short_cutoff', ...
        'available_date', {'short_shares'}, 'si_');
    panel.shortint = panel.si_short_shares ./ panel.formation_shrout;

    panel.size = panel.me_june;
    panel.nissa = panel.shrout_june ./ panel.shrout_june_lag12;
    panel.nissa(abs(panel.nissa - 1) < 1e-12) = nan;
    panel.fscore = panel.a_fscore;
    panel.debtiss = panel.a_debtiss;
    panel.repurch = panel.a_repurch;
    panel.accruals = panel.a_accruals;
    panel.growth = panel.a_growth;
    panel.aturnover = panel.a_aturnover;
    panel.gmargins = panel.a_gmargins;
    panel.noa = panel.a_noa;
    panel.inv = panel.a_inv;
    panel.invcap = panel.a_invcap;
    panel.igrowth = panel.a_igrowth;
    panel.sgrowth = panel.a_sgrowth;
    panel.roaa = panel.a_roaa;
    panel.roea = panel.a_roea;
    panel.gltnoa = panel.a_gltnoa;
    panel.price = panel.price_signal;

    panel.valprof = scs_cross_section_rank(panel.value, panel.date) ...
        + scs_cross_section_rank(panel.prof, panel.date);
    panel.valmom = scs_cross_section_rank(panel.value, panel.date) ...
        + scs_cross_section_rank(panel.mom, panel.date);
    panel.valmomprof = scs_cross_section_rank(panel.value, panel.date) ...
        + scs_cross_section_rank(panel.prof, panel.date) ...
        + scs_cross_section_rank(panel.mom, panel.date);
    panel.indmomrev = scs_cross_section_rank(panel.indmom, panel.date) ...
        + scs_cross_section_rank(panel.indrrevlv, panel.date);

    for lag = 1:12
        name = sprintf('wfr_ret_lag%d', lag);
        panel.(name) = scs_group_lag( ...
            panel.ret, panel.permno, lag, monthKey);
    end

    anomalyIds = cellfun(@char, {anomalyConfig.signals.id}, ...
        'UniformOutput', false);
    scs_require_columns(panel, anomalyIds, 'constructed anomaly panel');
    wfrNames = strcat('wfr_', ...
        cellstr(string(wfrConfig.ratio_characteristics)));
    wfrReturns = strcat('wfr_', ...
        cellstr(string(wfrConfig.return_characteristics)));
    scs_require_columns(panel, [wfrNames; wfrReturns], ...
        'constructed WFR panel');
    panel = sortrows(panel, {'date', 'permno'});
end


function panel = add_formation_values(panel)
    panel = sortrows(panel, {'permno', 'date'});
    panel.info_year = year(panel.date) - 1;
    beforeJuly = month(panel.date) <= 6;
    panel.info_year(beforeJuly) = panel.info_year(beforeJuly) - 1;
    panel.me_june = nan(height(panel), 1);
    panel.me_december = nan(height(panel), 1);
    panel.shrout_june = nan(height(panel), 1);
    panel.shrout_june_lag12 = nan(height(panel), 1);
    first = find([true; panel.permno(2:end) ~= panel.permno(1:end-1)]);
    last = [first(2:end) - 1; height(panel)];
    for i = 1:numel(first)
        rows = first(i):last(i);
        dates = panel.date(rows);
        localYears = year(dates);
        juneRows = find(month(dates) == 6);
        decemberRows = find(month(dates) == 12);
        formationJuneYear = localYears;
        formationJuneYear(month(dates) <= 6) = ...
            formationJuneYear(month(dates) <= 6) - 1;
        [foundJune, junePosition] = ismember(formationJuneYear, ...
            localYears(juneRows));
        [foundPreviousJune, previousJunePosition] = ismember( ...
            formationJuneYear - 1, localYears(juneRows));
        [foundDecember, decemberPosition] = ismember( ...
            panel.info_year(rows), localYears(decemberRows));
        target = rows(foundJune);
        source = rows(juneRows(junePosition(foundJune)));
        panel.me_june(target) = panel.me(source);
        panel.shrout_june(target) = panel.shrout(source);
        target = rows(foundPreviousJune);
        source = rows(juneRows(previousJunePosition(foundPreviousJune)));
        panel.shrout_june_lag12(target) = panel.shrout(source);
        target = rows(foundDecember);
        source = rows(decemberRows(decemberPosition(foundDecember)));
        panel.me_december(target) = panel.me(source);
    end
end


function assert_unique_keys(data, keys, label)
    group = findgroups(data(:, keys));
    counts = splitapply(@numel, data.(keys{1}), group);
    assert(all(counts == 1), 'SCS:DuplicateInputKey', ...
        '%s contains duplicate keys.', label);
end


function values = numeric_ratio(values, label)
    if isnumeric(values) || islogical(values)
        values = double(values);
        return
    end
    text = strtrim(string(values));
    missing = ismissing(text) | text == "" | text == "." ...
        | upper(text) == "NA" | upper(text) == "N/A";
    text = erase(text, "%");
    values = str2double(text);
    bad = ~missing & ~isfinite(values);
    assert(~any(bad), 'SCS:NonNumericFinancialRatio', ...
        'Financial-ratio field %s contains a nonnumeric value: %s', ...
        label, text(find(bad, 1)));
    values(missing) = nan;
end
