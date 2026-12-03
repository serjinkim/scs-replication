function summary = run_scs_author(outputRoot)
% Run the FF25 and 50-anomaly cases on the authors' released data
% (no WRDS data needed).

    repoRoot = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(repoRoot, 'code'));
    addpath(fullfile(repoRoot, 'code', 'author_compat'), '-begin');
    config = scs_config();
    if nargin < 1 || isempty(outputRoot)
        outputRoot = fullfile(repoRoot, 'results', 'author');
    end
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end

    rows = cell(numel(config.author_cases), 1);
    for i = 1:numel(config.author_cases)
        specification = config.author_cases(i);
        specification.cache_version = config.cache_version;
        paths = author_paths(repoRoot, specification.dataset);
        cacheKey = scs_cache_key([paths, {fullfile(repoRoot, 'code', ...
            'author_compat', 'SCS_L1L2est.m')}], specification);
        cachePath = fullfile(outputRoot, [specification.id '.mat']);
        report = [];
        if isfile(cachePath)
            cached = load(cachePath, 'report', 'cacheKey');
            if isfield(cached, 'cacheKey') && isequaln(cached.cacheKey, cacheKey)
                report = cached.report;
            end
        end
        if isempty(report)
            report = scs_run_author_case( ...
                specification.id, repoRoot, '');
            save(cachePath, 'report', 'cacheKey', '-v7.3');
        end
        rows{i} = table(string(specification.id), ...
            string(report.input.first_date), ...
            string(report.input.last_date), report.input.rows, ...
            report.input.assets, ...
            report.result.l2.optimal.objective, ...
            report.result.l2.optimal.kappa, ...
            report.result.l1l2.optimal.objective, ...
            report.result.l1l2.optimal.nonzero_count, ...
            'VariableNames', {'case_id', 'first_date', 'last_date', ...
            'observations', 'assets', 'l2_oos_r2', 'l2_kappa', ...
            'l1l2_oos_r2', 'l1l2_nonzero'});
    end
    summary = vertcat(rows{:});
    writetable(summary, fullfile(outputRoot, 'summary.csv'));

    % Figures 1-4, Table 1 and the anomaly row of Table 4 from the released
    % data, compared with the printed values.
    cases = struct();
    for i = 1:numel(config.author_cases)
        specification = config.author_cases(i);
        loaded = load(fullfile(outputRoot, [specification.id '.mat']), ...
            'report');
        suffix = 'raw';
        if specification.rotate_pc
            suffix = 'pc';
        end
        cases.([specification.dataset '_' suffix]).model = ...
            loaded.report.result;
    end
    table4 = author_table4(repoRoot, outputRoot, config);
    scs_write_results(cases, outputRoot, table4);
    scs_compare_tables({'author', outputRoot}, ...
        fullfile(repoRoot, 'code', 'published_results.csv'), outputRoot);
    scs_compare_data(repoRoot, '', fullfile(outputRoot, 'data_comparison.csv'));
end


function table4 = author_table4(repoRoot, outputRoot, config)
% Table 4 (train through 2004, test 2005-2017) on the released 50
% anomalies. Dates with a missing factor are dropped, like the authors'
% load_managed_portfolios does.
    dataRoot = fullfile(repoRoot, 'scs-og-code', 'Data');
    path = fullfile(outputRoot, 'managed_portfolios_anomaly50_author.csv');
    if ~isfile(path)  % written once so cached Table 4 models stay valid
        data = scs_read_table(fullfile(dataRoot, 'Instruments', ...
            'managed_portfolios_anom_d_50.csv'), {});
        data.date = scs_parse_date(data.date, 'author anomaly date');
        keep = all(isfinite(data{:, 2:end}), 2) ...
            & data.date <= datetime(config.paper_end);
        data = data(keep, :);
        data.date = string(data.date, 'MM/dd/yyyy');
        writetable(data, path);
    end

    dataset = struct('id', 'anomaly50', 'path', path, ...
        'kfold', config.samples.anomaly50.kfold, 'factor_count', 50, ...
        'paper_start', config.samples.anomaly50.paper_start, ...
        'paper_end', config.paper_end, ...
        'cache_version', config.cache_version);
    table4 = scs_evaluate_oos_table(repoRoot, dataset, ...
        fullfile(dataRoot, 'F-F_Research_Data_5_Factors_2x3_daily.csv'), ...
        fullfile(dataRoot, 'F-F_Momentum_Factor_daily.csv'), ...
        '2004-12-31', fullfile(outputRoot, 'table4_models'));
end


function paths = author_paths(repoRoot, dataset)
    dataRoot = fullfile(repoRoot, 'scs-og-code', 'Data');
    factors = {fullfile(dataRoot, ...
        'F-F_Research_Data_5_Factors_2x3_daily.csv'), ...
        fullfile(dataRoot, 'F-F_Momentum_Factor_daily.csv')};
    if strcmp(dataset, 'ff25')
        input = fullfile(dataRoot, ...
            '25_Portfolios_5x5_Daily_average_value_weighted_returns_daily.csv');
    else
        input = fullfile(dataRoot, 'Instruments', ...
            'managed_portfolios_anom_d_50.csv');
    end
    paths = [{input}, factors];
end
