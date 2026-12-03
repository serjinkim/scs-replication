diary('./outputs/replication-monthly-resume.log');
try
    cd('.');
    addpath(fullfile(pwd, 'code'));
    rehash;
    clear scs_build_monthly_signal_panel;
    fprintf('Verifying the existing daily cache before monthly-only repair\n');
    cfg_scs = scs_config();
    cache_scs = fullfile('data','processed','scratch_work','daily_sufficient_statistics.mat');
    old_scs = load(cache_scs,'signature');
    current_scs = scs_cache_key({ ...
        scs_find_input('data/raw', cfg_scs.file_names.crsp_daily), ...
        scs_find_input('data/raw', cfg_scs.file_names.ff3_daily), ...
        scs_find_input('data/raw', cfg_scs.file_names.crsp_daily_indexes)}, ...
        struct('stage','daily_signals','cache_version',cfg_scs.cache_version));
    previous_scs = old_scs.signature;
    paths_scs = {current_scs.implementation.path};
    changed_scs = endsWith(paths_scs, [filesep 'scs_build_monthly_signal_panel.m']);
    assert(nnz(changed_scs) == 1);
    unchanged_scs = current_scs;
    unchanged_scs.implementation(changed_scs) = previous_scs.implementation(changed_scs);
    assert(isequaln(previous_scs, unchanged_scs), 'SCS:DailyCacheChanged', ...
        'Daily cache inputs, settings, or other code have changed.');
    signature = current_scs;
    save(cache_scs, 'signature', '-append');
    disp('Reused the verified daily cache after the monthly-only repair.');
    monthly_scs = fullfile('data','processed','scratch_work','monthly_components.mat');
    old_monthly_scs = load(monthly_scs,'monthlyKey');
    monthlyKey = scs_cache_key({ ...
        scs_find_input('data/raw',cfg_scs.file_names.crsp_monthly), ...
        scs_find_input('data/raw',cfg_scs.file_names.crsp_security_info), ...
        scs_find_input('data/raw',cfg_scs.file_names.ff49_monthly), ...
        scs_find_input('data/raw',cfg_scs.file_names.compustat_annual), ...
        scs_find_input('data/raw',cfg_scs.file_names.compustat_quarterly), ...
        scs_find_input('data/raw',cfg_scs.file_names.ccm), ...
        scs_find_input('data/raw',cfg_scs.file_names.crsp_daily), ...
        scs_find_input('data/raw',cfg_scs.file_names.crsp_daily_indexes), ...
        scs_find_input('data/raw',cfg_scs.file_names.ff3_daily), ...
        fullfile(pwd,'code','ff49_sic_map.csv')}, ...
        struct('stage','monthly_components','config',cfg_scs));
    unchanged_monthly_scs = monthlyKey;
    unchanged_monthly_scs.implementation(changed_scs) = ...
        old_monthly_scs.monthlyKey.implementation(changed_scs);
    assert(isequaln(old_monthly_scs.monthlyKey,unchanged_monthly_scs), ...
        'SCS:MonthlyCacheChanged','Monthly component inputs or upstream code changed.');
    if ~isequaln(old_monthly_scs.monthlyKey,monthlyKey)
        save(monthly_scs,'monthlyKey','-append');
    end
    disp('Verified the monthly components checkpoint for the downstream join repair.');
    t_scs = runtests('code/tests');
    disp(t_scs);
    assert(numel(t_scs)==7 && all([t_scs.Passed]));
    sample_scs = scs_group_compound_return([0.1; 0.2; 0.3], [1; 1; 1], 1, 2, [1; 2; 3]);
    assert(all(isnan(sample_scs(1:2))) && abs(sample_scs(3) - 0.32) < 1e-12);
    disp('One-complete-window compound-return regression check passed.');
    disp('Starting input preparation');
    prepare_scs_inputs('data/raw');
    disp('Starting final replication');
    run_scs_replication(fullfile('data','processed','managed_portfolios'));
    disp('SCS replication completed');
catch e_scs
    disp(e_scs.identifier);
    disp(getReport(e_scs,'extended','hyperlinks','off'));
end
diary off
