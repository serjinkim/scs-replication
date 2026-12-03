function [annual, quarterly] = scs_prepare_compustat( ...
        annualPath, quarterlyPath, ccmPath, config)
% Build the Appendix D accounting signals from Compustat annual and
% quarterly data and map them to permno through the CCM links.

    links = scs_read_table(ccmPath, {'gvkey', 'lpermno', 'linkdt', ...
        'linkenddt', 'linktype', 'linkprim'});

    annualRaw = scs_read_table(annualPath, {'gvkey', 'datadate', 'fyear', ...
        'consol', 'indfmt', 'datafmt', 'curcd', 'at', 'act', 'che', 'lct', 'dlc', ...
        'txp', 'dp', 'ib', 'oancf', 'dltt', 'sstk', 'prstkc', 'cogs', ...
        'revt', 'gp', 'sale', 'dltis', 'dvc', 'mib', 'pstk', 'ceq', 'seq', ...
        'lt', 'txditc', 'pstkrv', 'pstkl', ...
        'ppegt', 'invt', 'capx', 'ppent', 'rect', 'aco', 'intan', 'ao', ...
        'ap', 'lco', 'lo'});
    annualRaw = filter_compustat(annualRaw, config.compustat, 'curcd');
    annualRaw.datadate = scs_parse_date(annualRaw.datadate, 'annual datadate');
    annualRaw = sortrows(annualRaw, {'gvkey', 'fyear', 'datadate'});
    [~, last] = unique(annualRaw(:, {'gvkey', 'fyear'}), 'rows', 'last');
    annualRaw = annualRaw(sort(last), :);
    annualRaw = add_annual_signals(annualRaw);
    annual = scs_apply_ccm_links(annualRaw, links, 'datadate', config.ccm);
    annual.info_year = double(annual.fyear);
    annual = sortrows(annual, {'permno', 'info_year', 'datadate'});
    key = findgroups(annual.permno, annual.info_year);
    counts = accumarray(key, 1);
    repeated = counts(key) > 1;
    % more than one gvkey can link to the same permno and fiscal year; keep
    % the latest report with datadate in or before the info year
    if any(repeated)
        eligible = ~repeated | year(annual.datadate) <= annual.info_year;
        annual = annual(eligible, :);
        tied = findgroups(annual.permno, annual.info_year, annual.datadate);
        assert(all(accumarray(tied, 1) == 1), ...
            'Compustat annual: tie on permno, info year and datadate');
        [~, last] = unique(annual(:, {'permno', 'info_year'}), 'rows', 'last');
        annual = annual(sort(last), :);
        fprintf('Compustat annual: %d repeated permno-years\n', ...
            nnz(counts > 1));
    end

    quarterlyRaw = scs_read_table(quarterlyPath, {'gvkey', 'datadate', ...
        'rdq', 'fyearq', 'fqtr', 'consol', 'indfmt', 'datafmt', 'curcdq', 'ibq', ...
        'atq', 'ltq', 'seqq', 'ceqq', 'pstkq', 'pstkrq', 'txditcq'});
    quarterlyRaw = filter_compustat( ...
        quarterlyRaw, config.compustat, 'curcdq');
    quarterlyRaw.datadate = scs_parse_date(quarterlyRaw.datadate, ...
        'quarterly datadate');
    quarterlyRaw.rdq = scs_parse_date(quarterlyRaw.rdq, 'quarterly rdq');
    quarterlyRaw = sortrows(quarterlyRaw, {'gvkey', 'datadate', 'rdq'});
    [~, last] = unique(quarterlyRaw(:, {'gvkey', 'datadate'}), ...
        'rows', 'last');
    quarterlyRaw = quarterlyRaw(sort(last), :);
    quarterlyRaw = add_quarterly_signals(quarterlyRaw);
    quarterly = scs_apply_ccm_links(quarterlyRaw, links, ...
        'datadate', config.ccm);
end


function data = filter_compustat(data, policy, currencyVariable)
    keep = upper(string(data.consol)) == upper(string(policy.consol)) ...
        & upper(string(data.indfmt)) == upper(string(policy.indfmt)) ...
        & upper(string(data.datafmt)) == upper(string(policy.datafmt)) ...
        & upper(string(data.(currencyVariable))) ...
            == upper(string(policy.currency));
    data = data(keep, :);
end


function data = add_annual_signals(data)
    data = sortrows(data, {'gvkey', 'fyear'});
    group = double(data.gvkey);
    yearKey = double(data.fyear);
    previousYear = scs_group_lag(yearKey, group, 1, yearKey);
    consecutive = double(data.fyear) - previousYear == 1;
    variables = {'at', 'act', 'che', 'lct', 'dlc', 'txp', 'dp', 'ib', ...
        'dltt', 'cogs', 'revt', 'sale', 'ppegt', 'invt', 'capx', 'rect', 'aco', ...
        'ap', 'lco'};
    lag = struct();
    for i = 1:numel(variables)
        lag.(variables{i}) = scs_group_lag(double(data.(variables{i})), ...
            group, 1, yearKey);
        lagged = lag.(variables{i});
        lagged(~consecutive) = nan;
        lag.(variables{i}) = lagged;
    end
    data.be = ff_book_equity(data.seq, data.ceq, data.pstk, ...
        data.at - data.lt, data.txditc, data.pstkrv, data.pstkl);
    data.prof = double(data.gp) ./ double(data.at);
    roa = double(data.ib) ./ lag.at;
    lagRoa = scs_group_lag(roa, group, 1, yearKey);
    debtToAssets = double(data.dltt) ./ double(data.at);
    lagDebtToAssets = lag.dltt ./ lag.at;
    currentRatio = double(data.act) ./ double(data.lct);
    lagCurrentRatio = lag.act ./ lag.lct;
    grossMargin = 1 - double(data.cogs) ./ double(data.revt);
    lagGrossMargin = 1 - lag.cogs ./ lag.revt;
    turnover = double(data.revt) ./ double(data.at);
    lagTurnover = lag.revt ./ lag.at;
    data.fscore = double(data.ib > 0) + double(roa - lagRoa > 0) ...
        + double(data.oancf > 0) + double(data.oancf > data.ib) ...
        + double(debtToAssets - lagDebtToAssets < 0 | data.dltt == 0 ...
            | lag.dltt == 0) ...
        + double(currentRatio - lagCurrentRatio > 0) ...
        + double(data.sstk - data.prstkc <= 0) ...
        + double(grossMargin - lagGrossMargin > 0) ...
        + double(turnover - lagTurnover > 0);
    fscoreInputs = [double(data.ib), roa, lagRoa, double(data.oancf), ...
        debtToAssets, lagDebtToAssets, double(data.dltt), lag.dltt, ...
        currentRatio, lagCurrentRatio, double(data.sstk), ...
        double(data.prstkc), grossMargin, lagGrossMargin, turnover, ...
        lagTurnover];
    data.fscore(~all(isfinite(fscoreInputs), 2)) = nan;
    data.debtiss = nan(height(data), 1);
    valid = isfinite(data.dltis);
    data.debtiss(valid) = double(data.dltis(valid) <= 0);
    data.repurch = nan(height(data), 1);
    valid = isfinite(data.prstkc);
    data.repurch(valid) = double(data.prstkc(valid) > 0);
    data.accruals = ((double(data.act) - lag.act) ...
        - (double(data.che) - lag.che) ...
        - (double(data.lct) - lag.lct) ...
        + (double(data.dlc) - lag.dlc) ...
        + (double(data.txp) - lag.txp) ...
        - (double(data.dp) - lag.dp)) ./ ((double(data.at) + lag.at) / 2);
    data.growth = double(data.at) ./ lag.at;
    data.aturnover = double(data.sale) ./ double(data.at);
    data.gmargins = double(data.gp) ./ double(data.sale);
    data.inv = ((double(data.ppegt) - lag.ppegt) ...
        + (double(data.invt) - lag.invt)) ./ lag.at;
    data.invcap = double(data.capx) ./ double(data.ppent);
    data.igrowth = double(data.capx) ./ lag.capx;
    data.sgrowth = double(data.sale) ./ lag.sale;
    data.roaa = double(data.ib) ./ double(data.at);
    data.roea = double(data.ib) ./ data.be;
    noa = (double(data.rect) + double(data.invt) + double(data.aco) ...
        + double(data.ppent) + double(data.intan) + double(data.ao) ...
        - double(data.ap) - double(data.lco) - double(data.lo)) ...
        ./ double(data.at);
    lagNoa = scs_group_lag(noa, group, 1, yearKey);
    accrualComponent = ((double(data.rect) - lag.rect) ...
        + (double(data.invt) - lag.invt) ...
        + (double(data.aco) - lag.aco) ...
        - (double(data.ap) - lag.ap) ...
        - (double(data.lco) - lag.lco) - double(data.dp)) ...
        ./ ((double(data.at) + lag.at) / 2);
    data.gltnoa = noa - lagNoa - accrualComponent;
    data.noa = (double(data.at) - double(data.che)) ...
        - (double(data.at) - double(data.dlc) - double(data.dltt) ...
        - double(data.mib) - double(data.pstk) - double(data.ceq));
end


function data = add_quarterly_signals(data)
    data = sortrows(data, {'gvkey', 'datadate'});
    groups = double(data.gvkey);
    quarterKey = 4 * double(data.fyearq) + double(data.fqtr);
    data.beq = ff_book_equity(data.seqq, data.ceqq, data.pstkq, ...
        data.atq - data.ltq, data.txditcq, data.pstkrq, nan);
    % after a fiscal year-end change the same fyearq/fqtr can show up twice;
    % skip those quarters when computing SUE
    keyGroups = findgroups(groups, quarterKey);
    keyCounts = accumarray(keyGroups, 1);
    unambiguousRows = find(keyCounts(keyGroups) == 1);
    fprintf('Compustat SUE: %d repeated fiscal quarters (%d firms) skipped\n', ...
        sum(keyCounts > 1), numel(unique(groups(keyCounts(keyGroups) > 1))));
    groups = groups(unambiguousRows);
    quarterKey = quarterKey(unambiguousRows);
    earnings = double(data.ibq(unambiguousRows));
    ibLag4 = scs_group_lag(earnings, groups, 4, quarterKey);
    change = earnings - ibLag4;
    data.sue = nan(height(data), 1);
    [~, first] = unique(groups, 'stable');
    first = [first; numel(groups) + 1];
    for company = 1:(numel(first) - 1)
        rows = first(company):(first(company + 1) - 1);
        local = change(rows);
        localKeys = quarterKey(rows);
        for t = 1:numel(rows)
            [found, source] = ismember(localKeys(t) - (1:8), localKeys);
            if all(found)
                history = local(source);
                if all(isfinite(history)) && std(history) > 0
                    data.sue(unambiguousRows(rows(t))) = local(t) / std(history);
                end
            end
        end
    end
end


function be = ff_book_equity(seq, ceq, pstk, atMinusLt, txditc, pstkrv, pstkl)
% Fama-French book equity: stockholders' equity + deferred taxes -
% preferred stock. Equity is SEQ, else CEQ+PSTK, else AT-LT; preferred
% stock is redemption, else liquidating, else par value, else zero.
    equity = first_available(seq, ceq + pstk, atMinusLt);
    preferred = first_available(pstkrv, pstkl, pstk, 0);
    be = equity + first_available(txditc, 0) - preferred;
    be(be <= 0) = nan;
end


function out = first_available(varargin)
    out = nan(size(varargin{1}));
    for i = 1:numel(varargin)
        value = double(varargin{i}) .* ones(size(out));
        out(isnan(out)) = value(isnan(out));
    end
end
