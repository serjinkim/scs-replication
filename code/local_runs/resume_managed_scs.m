diary('./outputs/replication-managed-resume.log');
try
    repo = '.';
    cd(repo);
    addpath(fullfile(repo,'code'));
    rehash;
    clear scs_expand_nonlinear scs_build_managed_returns;
    t_scs = runtests('code/tests');
    disp(t_scs);
    assert(numel(t_scs)==7 && all([t_scs.Passed]));
    base = [repmat(1/14,7,2); -1/2,0; 0,-1/2];
    available = [true(7,2); true,false; false,true];
    [expanded,~,diag] = scs_expand_nonlinear(base,{'x','y'},available);
    assert(~diag.valid_columns(3) && all(expanded(:,3)==0));
    disp('Constant interaction regression check passed.');
    cfg = scs_config();
    raw = fullfile(repo,'data','raw');
    scratch = fullfile(repo,'data','processed','scratch_work');
    input = fullfile(repo,'data','processed','managed_portfolios');
    disp('Loading the completed monthly signal panel.');
    data = load(fullfile(scratch,'monthly_signal_panel.mat'),'panel');
    fprintf('Loaded the monthly signal panel with %d stock-month rows.\n',height(data.panel));
    scs_build_managed_returns(data.panel,fullfile(scratch,'daily_chunks'), ...
        scs_find_input(raw,cfg.file_names.crsp_daily_indexes), ...
        scs_find_input(raw,cfg.file_names.ff3_daily),input,cfg);
    disp('Managed portfolio construction completed.');
catch e_scs
    disp(e_scs.identifier);
    disp(getReport(e_scs,'extended','hyperlinks','off'));
end
clear data expanded
try
    addpath('./work');
    disp('Starting final estimation for datasets with all original-date variants.');
    run_scs_available();
    disp('Available-sample estimation completed.');
catch e_scs
    disp(e_scs.identifier);
    disp(getReport(e_scs,'extended','hyperlinks','off'));
end
diary off
