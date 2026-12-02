base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(base,'code','local_runs'));
diary(fullfile(base,'outputs','anomaly-fscore','matlab.log'));
try
    build_anomaly_match(false);
    build_anomaly_match(true);
    disp('MATCHED ANOMALY INPUTS COMPLETE');
    estimate_anomaly_match();
    disp('MATCHED ANOMALY ESTIMATION COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('MATCHED ANOMALY RUN FAILED');
end
diary off
