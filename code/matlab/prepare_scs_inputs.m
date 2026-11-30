function report = prepare_scs_inputs(dataRoot, outputRoot)
%PREPARE_SCS_INPUTS Build author-compatible scratch replication inputs.
%
% Usage:
%   prepare_scs_inputs('E:\AP_Project\downloads', 'data/processed')
%
% The function performs no estimation. It constructs the 50-anomaly, WFR,
% and nonlinear managed-return panels for the paper, frozen-extension, and
% combined-extension samples.

    if nargin < 1 || isempty(dataRoot)
        error('SCS:DataRootRequired', ...
            'Pass the directory containing the inventoried raw datasets.');
    end
    repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    if nargin < 2 || isempty(outputRoot)
        outputRoot = fullfile(repoRoot, 'data', 'processed', ...
            'managed_portfolios');
    end
    addpath(genpath(fullfile(repoRoot, 'code', 'matlab')));
    config = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'replication.json')));
    anomalyConfig = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'characteristics', 'anomalies.json')));
    wfrConfig = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'characteristics', 'wfr.json')));

    preflight = scs_preflight_inputs(dataRoot, config);
    paths = preflight.paths;
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    ff25Report = scs_prepare_ff25_inputs(paths.ff25_daily, ...
        paths.ff3_daily, outputRoot, config);
    workRoot = fullfile(fileparts(outputRoot), 'scratch_work');
    if ~isfolder(workRoot)
        mkdir(workRoot);
    end

    sicMap = scs_parse_ff49_sic_map(paths.ff49_sic_map);
    dailySignals = scs_compute_daily_signals(paths.crsp_daily, ...
        paths.ff3_daily, paths.crsp_daily_indexes, workRoot);
    monthly = scs_prepare_crsp_monthly(paths.crsp_monthly, ...
        paths.crsp_security_info, sicMap);
    ff49 = scs_read_ken_french_table(paths.ff49_monthly, 'monthly', ...
        {'Agric', 'Food', 'Other'});
    monthly = scs_add_crsp_signals(monthly, ff49, dailySignals);
    [annual, quarterly] = scs_prepare_compustat( ...
        paths.compustat_annual, paths.compustat_quarterly, paths.ccm, config);
    panel = scs_build_monthly_signal_panel(monthly, annual, quarterly, ...
        paths.financial_ratios, paths.short_interest, ...
        anomalyConfig, wfrConfig);
    save(fullfile(workRoot, 'monthly_signal_panel.mat'), 'panel', '-v7.3');

    managed = scs_build_managed_returns(panel, ...
        fullfile(workRoot, 'daily_chunks'), paths.crsp_daily_indexes, ...
        paths.ff3_daily, outputRoot, config, anomalyConfig, wfrConfig);

    report = struct();
    report.schema_version = 1;
    report.status = 'prepared';
    report.data_root = char(dataRoot);
    report.output_root = char(outputRoot);
    report.first_managed_date = char(string(min(managed.date), 'yyyy-MM-dd'));
    report.last_managed_date = char(string(max(managed.date), 'yyyy-MM-dd'));
    report.paper_end = config.paper_end;
    report.extension_start = config.extension_start;
    report.generated_at_utc = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX'));
    report.input_paths = paths;
    report.ff25 = ff25Report;
    scs_write_json(fullfile(outputRoot, 'preparation_manifest.json'), report);
end
