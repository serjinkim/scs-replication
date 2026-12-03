diary('./outputs/adjusted-matlab.log');
try
    cd('.');
    addpath('code');
    cfg = scs_config();
    cfgRaw = cfg.file_names;
    scratch = fullfile('data','processed','scratch_work');
    adjusted = fullfile('data','processed','adjusted_samples');
    state = load(fullfile(scratch,'monthly_signal_panel.mat'),'panel');
    disp('Loaded the monthly signal panel for adjusted samples.');
    scs_build_adjusted_returns(state.panel,fullfile(scratch,'daily_chunks'), ...
        scs_find_input('data/raw',cfgRaw.crsp_daily_indexes), ...
        scs_find_input('data/raw',cfgRaw.ff3_daily),adjusted,cfg);
    clear state
    run_adjusted_estimates();
    disp('Adjusted replication completed.');
catch ex
    disp(ex.identifier);
    disp(getReport(ex,'extended','hyperlinks','off'));
end
diary off
