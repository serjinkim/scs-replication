diary('./outputs/wfr-raw-audit.log');
try
 addpath('./work');
 run_wfr_weight_raw();
 disp('WEIGHT COVERAGE COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
