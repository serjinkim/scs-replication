base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(base,'code','local_runs'));
diary(fullfile(base,'outputs','anomaly-extension','combined-matlab.log'));
try
    estimate_anomaly_combined();
    disp('COMBINED ESTIMATION COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('COMBINED ESTIMATION FAILED');
end
diary off
