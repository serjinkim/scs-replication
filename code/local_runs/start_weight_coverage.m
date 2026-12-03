diary('./outputs/anomaly-weight-audit.log');
try
 addpath('./work');
 run_weight_coverage();
 disp('WEIGHT COVERAGE COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
