root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root,'code','local_runs'));
diary off
diary(fullfile(root,'outputs','wfr80-extension-matlab.log'));
try
    estimate_wfr80_priority();
    disp('WFR80 EXTENSION COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('WFR80 EXTENSION FAILED');
end
diary off
