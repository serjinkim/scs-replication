diary('./outputs/wfr-fast-audit.log');
try
 addpath('./work');
 run_wfr_weight_fast();
 disp('WEIGHT COVERAGE COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
