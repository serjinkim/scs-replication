function monthly = scs_attach_security_info( ...
        monthly, securityPath, observationDate)
% Attach CRSP security info (exchange, SIC, share type, ...) in effect on
% each row's observationDate; columns get the prefix sec_.

    if nargin < 3 || isempty(observationDate)
        observationDate = 'date';
    end

    security = scs_read_table(securityPath, {'permno', 'secinfostartdt', ...
        'secinfoenddt', 'primaryexch', 'siccd', 'tradingstatusflg', ...
        'usincflg', 'securitytype', 'securitysubtype', 'sharetype'});
    security.permno = double(security.permno);
    security.start_date = scs_parse_date(security.secinfostartdt, ...
        'SecInfoStartDt');
    endText = strtrim(string(security.secinfoenddt));
    openEnded = ismissing(endText) | endText == "" | endText == "." ...
        | upper(endText) == "E";
    security.end_date = NaT(height(security), 1);
    security.end_date(~openEnded) = scs_parse_date( ...
        endText(~openEnded), 'SecInfoEndDt');
    security.primaryexch = string(security.primaryexch);
    security.siccd = double(security.siccd);
    textVariables = {'tradingstatusflg', 'usincflg', 'securitytype', ...
        'securitysubtype', 'sharetype'};
    for i = 1:numel(textVariables)
        security.(textVariables{i}) = string(security.(textVariables{i}));
    end
    security = security(:, {'permno', 'start_date', 'end_date', ...
        'primaryexch', 'siccd', 'tradingstatusflg', 'usincflg', ...
        'securitytype', 'securitysubtype', 'sharetype'});
    attached = [{'end_date', 'primaryexch', 'siccd'}, textVariables];
    monthly = scs_asof_join(monthly, security, observationDate, ...
        'start_date', attached, 'sec_');
    outside = ~isnat(monthly.sec_end_date) ...
        & monthly.(observationDate) > monthly.sec_end_date;
    monthly.sec_primaryexch(outside) = missing;
    monthly.sec_siccd(outside) = nan;
    for i = 1:numel(textVariables)
        monthly.(['sec_' textVariables{i}])(outside) = missing;
    end
end
