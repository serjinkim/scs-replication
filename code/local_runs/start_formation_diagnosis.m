diary('./outputs/anomaly-formation-diagnosis.log');
try
 addpath('./work');
 diagnose_formation_coverage();
 disp('FORMATION DIAGNOSIS COMPLETE');
catch e
 disp(e.identifier);
 disp(getReport(e,'extended','hyperlinks','off'));
end
diary off
