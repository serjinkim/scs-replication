function report = prepare_scs_inputs(dataRoot, outputRoot)
% Build the managed-portfolio CSVs from raw data, in the authors' format
% (no estimation here). Anomaly, WFR and nonlinear panels, each for the
% paper, frozen_extended and combined samples.
%
% Usage:
%   prepare_scs_inputs('data/raw')   % writes data/processed/managed_portfolios

    if nargin < 1 || isempty(dataRoot)
        error('pass the folder with the raw data files');
    end
    repoRoot = fileparts(fileparts(mfilename('fullpath')));
    if nargin < 2 || isempty(outputRoot)
        outputRoot = fullfile(repoRoot, 'data', 'processed', ...
            'managed_portfolios');
    end
    addpath(fullfile(repoRoot, 'code'));
    config = scs_config();

    checked = scs_check_inputs(dataRoot, config);
    paths = checked.paths;
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    ff25Report = scs_prepare_ff25_inputs(paths.ff25_daily, ...
        paths.ff3_daily, outputRoot, config);
    workRoot = fullfile(fileparts(outputRoot), 'scratch_work');
    if ~isfolder(workRoot)
        mkdir(workRoot);
    end

    % FF49 industries: SIC ranges from Ken French's Siccodes49.txt
    sicMap = readtable(fullfile(repoRoot, 'code', 'ff49_sic_map.csv'), ...
        'TextType', 'string');
    assert(numel(unique(sicMap.industry_code)) == 49, ...
        'code/ff49_sic_map.csv should have 49 industries');
    dailySignals = scs_compute_daily_signals(paths.crsp_daily, ...
        paths.ff3_daily, paths.crsp_daily_indexes, workRoot, ...
        config.cache_version);
    monthlyKey = scs_cache_key({paths.crsp_monthly, paths.crsp_security_info, ...
        paths.ff49_monthly, paths.compustat_annual, paths.compustat_quarterly, ...
        paths.ccm, paths.crsp_daily, paths.crsp_daily_indexes, paths.ff3_daily, ...
        fullfile(repoRoot, 'code', 'ff49_sic_map.csv')}, ...
        struct('stage', 'monthly_components', 'config', config));
    monthlyCache = fullfile(workRoot, 'monthly_components.mat');
    useMonthlyCache = false;
    if isfile(monthlyCache)
        cached = load(monthlyCache, 'monthlyKey');
        useMonthlyCache = isfield(cached, 'monthlyKey') ...
            && isequaln(cached.monthlyKey, monthlyKey);
    end
    if useMonthlyCache
        cached = load(monthlyCache, 'monthly', 'annual', 'quarterly');
        monthly = cached.monthly;
        annual = cached.annual;
        quarterly = cached.quarterly;
        clear cached
        disp('loaded cached monthly components');
    else
        monthly = scs_prepare_crsp_monthly(paths.crsp_monthly, ...
            paths.crsp_security_info, sicMap);
        ff49 = scs_read_ken_french_table(paths.ff49_monthly, 'monthly', ...
            {'Agric', 'Food', 'Other'});
        monthly = scs_add_crsp_signals(monthly, ff49, dailySignals);
        [annual, quarterly] = scs_prepare_compustat( ...
            paths.compustat_annual, paths.compustat_quarterly, paths.ccm, config);
        save(monthlyCache, 'monthlyKey', 'monthly', 'annual', 'quarterly', '-v7.3');
        disp('saved monthly components cache');
    end
    panel = scs_build_monthly_signal_panel(monthly, annual, quarterly, ...
        paths.financial_ratios, paths.short_interest, config);
    save(fullfile(workRoot, 'monthly_signal_panel.mat'), 'panel', '-v7.3');

    managed = scs_build_managed_returns(panel, ...
        fullfile(workRoot, 'daily_chunks'), paths.crsp_daily_indexes, ...
        paths.ff3_daily, outputRoot, config);
    coverage = write_coverage(outputRoot, config, ff25Report);

    report = struct();
    report.status = 'prepared';
    report.data_root = char(dataRoot);
    report.output_root = char(outputRoot);
    report.first_managed_date = char(string(min(managed.date), 'yyyy-MM-dd'));
    report.last_managed_date = char(string(max(managed.date), 'yyyy-MM-dd'));
    report.paper_end = config.paper_end;
    report.extension_start = config.extension_start;
    report.input_paths = paths;
    report.ff25 = ff25Report;
    report.coverage_file = fullfile(outputRoot, 'coverage.csv');
    report.coverage_rows = height(coverage);
    scs_write_json(fullfile(outputRoot, 'preparation_manifest.json'), report);
end


function coverage = write_coverage(outputRoot, config, ff25Report)
    datasets = {'ff25', 'anomaly50', 'wfr80', 'anomaly1375', 'wfr3400'};
    variants = {'paper', 'frozen_extended', 'combined'};
    rows = cell(numel(datasets) * numel(variants), 1);
    cursor = 0;
    for i = 1:numel(datasets)
        for j = 1:numel(variants)
            cursor = cursor + 1;
            id = datasets{i};
            variant = variants{j};
            path = fullfile(outputRoot, sprintf( ...
                'managed_portfolios_%s_d_%s.csv', id, variant));
            [serialDates, returns] = scs_load_managed(path, struct());
            dates = datetime(serialDates, 'ConvertFrom', 'datenum');
            factors = size(returns, 2);
            assert(factors == config.samples.(id).factor_count, ...
                '%s %s has %d factors, expected %d', id, variant, ...
                factors, config.samples.(id).factor_count);
            rows{cursor} = table(string(id), string(variant), factors, ...
                numel(dates), string(dates(1), 'yyyy-MM-dd'), ...
                string(dates(end), 'yyyy-MM-dd'), ...
                'VariableNames', {'dataset', 'variant', 'factor_count', ...
                'observations', 'first_date', 'last_date'});
        end
    end
    coverage = vertcat(rows{:});
    coverage.excluded_date = strings(height(coverage), 1);
    coverage.excluded_series = strings(height(coverage), 1);
    coverage.exclusion_reason = strings(height(coverage), 1);
    if ~isempty(ff25Report.excluded_trading_dates)
        exclusion = ff25Report.excluded_trading_dates;
        ff25Rows = coverage.dataset == "ff25";
        coverage.excluded_date(ff25Rows) = string(exclusion.date);
        coverage.excluded_series(ff25Rows) = string(exclusion.affected_series);
        coverage.exclusion_reason(ff25Rows) = string(exclusion.reason);
    end
    writetable(coverage, fullfile(outputRoot, 'coverage.csv'));
end
