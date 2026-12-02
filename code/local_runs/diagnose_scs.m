diary('./outputs/held-return-diagnosis.log');
repo = '.';
cd(repo);
addpath(fullfile(repo,'code'));
addpath('./work');
clear diagnose_managed_returns;
config = scs_config();
raw = fullfile(repo,'data','raw');
scratch = fullfile(repo,'data','processed','scratch_work');
input = fullfile(repo,'data','processed','managed_portfolios');
state = load(fullfile(scratch,'monthly_signal_panel.mat'),'panel');
checks = {'1963-07-01','1964-09-01','1968-09-01','1973-11-01','1974-02-01','2018-01-01','2025-12-01'};
for check = checks
    fprintf('Checking held-return coverage in %s.\n',check{1});
    try
        diagnose_managed_returns(state.panel,fullfile(scratch,'daily_chunks'), ...
            scs_find_input(raw,config.file_names.crsp_daily_indexes), ...
            scs_find_input(raw,config.file_names.ff3_daily),input,config,datetime(check{1}));
    catch e_scs
        disp(e_scs.identifier);
        disp(e_scs.message);
    end
end
clear state
diary off
