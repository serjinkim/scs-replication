diary('./outputs/anomaly-no-fscore-audit.log');
try
 addpath('./work');
 run_no_fscore_coverage();
 disp('WEIGHT COVERAGE COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
