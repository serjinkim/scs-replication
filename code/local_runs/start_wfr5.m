base=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(base,'code','local_runs'));
diary(fullfile(base,'outputs','wfr5-matlab.log'));
try
    build_wfr5_returns();
    disp('WFR 5 percent inputs verified and saved.');
    estimate_wfr5();
    disp('WFR 5 percent estimation complete.');
catch ex
    disp(ex.identifier);
    disp(getReport(ex,'extended','hyperlinks','off'));
end
diary off
