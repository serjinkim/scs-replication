diary('./outputs/adjusted-matlab.log');
try
    cd('.');
    addpath('code');
    disp('Resuming adjusted model estimation from saved fits.');
    run_adjusted_estimates();
    disp('Adjusted replication completed.');
catch ex
    disp(ex.identifier);
    disp(getReport(ex,'extended','hyperlinks','off'));
end
diary off
