diary('./outputs/replication-daily-rebuild.log');
try
    cd('.');
    addpath('code');
    rehash;
    clear scs_compute_daily_signals;
    t_scs = runtests('code/tests');
    disp(t_scs);
    assert(numel(t_scs)==7 && all([t_scs.Passed]));
    checkRoot = './work/daily-check';
    checkWork = tempname(checkRoot);
    scs_compute_daily_signals(fullfile(checkRoot,'daily.csv'), ...
        fullfile(checkRoot,'factors.csv'),fullfile(checkRoot,'indexes.csv'),checkWork,0);
    checked = load(fullfile(checkWork,'daily_sufficient_statistics.mat'),'accumulated');
    assert(isequal(checked.accumulated.n,[2;1]));
    assert(max(abs(checked.accumulated.sy - [0.0298;0.0299])) < 1e-12);
    disp('Synthetic daily deduplication check passed.');
    disp('Starting input preparation with corrected daily CRSP data');
    prepare_scs_inputs('data/raw');
    disp('Starting final replication');
    run_scs_replication(fullfile('data','processed','managed_portfolios'));
    disp('SCS replication completed');
catch e_scs
    disp(e_scs.identifier);
    disp(getReport(e_scs,'extended','hyperlinks','off'));
end
diary off
