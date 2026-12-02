function panel = scs_build_monthly_signal_panel(monthly, annual, quarterly, ...
        ratioPath, shortPath, config)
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

    [income, balance] = quarterly_availability(quarterly);
    panel.quarterly_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, income, 'quarterly_cutoff', ...
        'rdq', {'ibq', 'sue'}, 'q_', true);
    panel = scs_asof_join(panel, balance, 'date', ...
        'available_for_formation', {'atq', 'beq'}, 'q_lag3_', true);
    monthKey = 12 * year(panel.date) + month(panel.date);
    meLag1 = scs_group_lag(panel.me, panel.permno, 1, monthKey);
    meLag4 = scs_group_lag(panel.me, panel.permno, 4, monthKey);
    panel.valuem = panel.q_lag3_beq ./ meLag1;
    panel.sue = panel.q_sue;
    panel.roe = panel.q_ibq ./ panel.q_lag3_beq;
    panel.rome = panel.q_ibq ./ meLag4;
    panel.roa = panel.q_ibq ./ panel.q_lag3_atq;

    % WFR item 61 (be, total book equity) is not in the WRDS ratio file; it
    % is the annual Fama-French book equity used for value (see README).
    ratioVariables = setdiff(config.wfr_ratio_ids, {'be'}, 'stable');
    ratios = scs_read_table(ratioPath, [{'permno', 'public_date'}, ...
        reshape(ratioVariables, 1, [])]);
    ratios.permno = double(ratios.permno);
    ratios.public_date = scs_parse_date(ratios.public_date, ...
        'financial-ratio public_date');
    for ratioIndex = 1:numel(ratioVariables)
        ratioName = ratioVariables{ratioIndex};
        ratios.(ratioName) = numeric_ratio(ratios.(ratioName), ratioName);
    end
    ratios = sortrows(ratios, {'permno', 'public_date'});
    repeated = find([false; ratios.permno(2:end) == ratios.permno(1:end-1) ...
        & ratios.public_date(2:end) == ratios.public_date(1:end-1)]);
    if ~isempty(repeated)
        values = ratios{repeated, ratioVariables};
        previous = ratios{repeated - 1, ratioVariables};
        matching = values == previous | (isnan(values) & isnan(previous));
        conflict = find(~all(matching, 2), 1);
        if ~isempty(conflict)
            row = repeated(conflict);
            error('SCS:ConflictingFinancialRatios', ...
                'Conflicting WRDS ratios for PERMNO %d on %s in %s.', ...
                ratios.permno(row), char(string(ratios.public_date(row), 'yyyy-MM-dd')), ...
                ratioPath);
        end
        fprintf('WRDS financial ratios: collapsed %d repeated rows with matching ratios.\n', ...
            numel(repeated));
        ratios(repeated, :) = [];
    end
    assert_unique_keys(ratios, {'permno', 'public_date'}, ...
        'WRDS financial-ratio observations');
    panel.ratio_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, ratios, 'ratio_cutoff', 'public_date', ...
        ratioVariables, 'wfr_', true);
    panel.wfr_be = panel.a_be;

    shortInterest = read_short_interest(shortPath, config);
    panel.short_cutoff = dateshift( ...
        panel.date - calmonths(1), 'end', 'month');
    panel = scs_asof_join(panel, shortInterest, 'short_cutoff', ...
        'available_date', {'short_shares'}, 'si_', true);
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

    anomalyIds = config.anomaly_ids;
    scs_require_columns(panel, anomalyIds, 'constructed anomaly panel');
    wfrNames = strcat('wfr_', ...
        config.wfr_ratio_ids);
    wfrReturns = strcat('wfr_', ...
        config.wfr_return_ids);
    scs_require_columns(panel, [wfrNames, wfrReturns], ...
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


function [income, balance] = quarterly_availability(quarterly)
% Appendix D: quarterly items are used once announced (rdq) by the prior
% month-end; BEQ and ATQ enter as BEQ_-3 and ATQ_-3, so they also need a
% fiscal quarter-end at least three months before. If several reports
% become usable on the same date, keep the latest fiscal quarter.
    quarterly = quarterly(~isnat(quarterly.rdq), :);
    income = latest_per_key(quarterly(:, {'permno', 'datadate', 'rdq', ...
        'ibq', 'sue'}), 'rdq', 'datadate');
    balance = quarterly(:, {'permno', 'datadate', 'rdq', 'atq', 'beq'});
    balance.available_for_formation = max( ...
        dateshift(balance.rdq + calmonths(1), 'end', 'month'), ...
        dateshift(balance.datadate + calmonths(3), 'end', 'month'));
    balance = latest_per_key(balance, 'available_for_formation', 'datadate');
end


function data = latest_per_key(data, keyDate, orderDate)
% One row per (permno, keyDate): the one with the latest orderDate.
    data = sortrows(data, {'permno', keyDate, orderDate});
    [~, last] = unique(data(:, {'permno', keyDate}), 'rows', 'last');
    data = data(last, :);
end


function data = read_short_interest(path, config)
% Combined Compustat/FINRA file already mapped to PERMNO. Assumptions
% (data/README.md): a blank available_date is short_date + 14 days;
% duplicate positions are averaged; for each release date the latest
% position is kept.
    data = scs_read_table(path, ...
        {'permno', 'short_date', 'available_date', 'short_shares'});
    data.permno = scs_parse_numeric(data.permno, 'permno');
    data.short_date = scs_parse_date(data.short_date, 'short_date');
    data.available_date = scs_parse_date(data.available_date, ...
        'available_date');
    data.short_shares = scs_parse_numeric(data.short_shares, 'short_shares');
    data = data(isfinite(data.permno) & ~isnat(data.short_date) ...
        & data.short_shares >= 0, :);
    blank = isnat(data.available_date);
    data.available_date(blank) = data.short_date(blank) ...
        + caldays(config.short_interest.missing_release_lag_days);

    [group, permno, shortDate, availableDate] = findgroups(data.permno, ...
        data.short_date, data.available_date);
    shortShares = splitapply(@mean, data.short_shares, group);
    data = table(permno, shortDate, availableDate, shortShares, ...
        'VariableNames', {'permno', 'short_date', 'available_date', ...
        'short_shares'});
    data = latest_per_key(data, 'available_date', 'short_date');
end
