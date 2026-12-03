root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(root,'code','local_runs'));
diary off
diary(fullfile(root,'outputs','wfr80-baseline-delivery.log'));
try
    finish_wfr80();
    disp('WFR80 BASELINE DELIVERY COMPLETE');
catch ex
    disp(getReport(ex,'extended','hyperlinks','off'));
    disp('WFR80 BASELINE DELIVERY FAILED');
end
diary off
