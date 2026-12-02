base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(base,'code','local_runs'));
root=fullfile(base,'outputs','anomaly-long');
diary(fullfile(root,'matlab.log'));
try
    if ~isfile(fullfile(root,'components_49.mat')), build_anomaly_long(true); end
    estimate_anomaly_long();
    disp('LONG ANOMALY ESTIMATION COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('LONG ANOMALY ESTIMATION FAILED');
end
diary off
