base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(base,'code','local_runs'));
diary(fullfile(base,'outputs','anomaly-extension','matlab.log'));
try
    build_anomaly_extension(false);
    build_anomaly_extension(true);
    finish_anomaly_extension();
    disp('ANOMALY EXTENSION COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('ANOMALY EXTENSION FAILED');
end
diary off
