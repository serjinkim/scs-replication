diary('./outputs/anomaly-nonlinear-formation.log');
try
 addpath('./work');
 diagnose_nonlinear_formation();
 disp('FORMATION DIAGNOSIS COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
