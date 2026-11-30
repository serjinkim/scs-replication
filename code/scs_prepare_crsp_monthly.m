function monthly = scs_prepare_crsp_monthly(path, securityPath, sicMap)
%SCS_PREPARE_CRSP_MONTHLY Standardize CRSP CIZ monthly observations.

    required = {'permno', 'permco', 'mthcaldt', 'mthprc', 'mthcap', ...
        'mthret', 'mthretx', 'mthvol', 'shrout'};
    monthly = scs_read_table(path, required);
    monthly.date = scs_parse_date(monthly.mthcaldt, 'MthCalDt');
    monthly.permno = double(monthly.permno);
    monthly.permco = double(monthly.permco);
    monthly.ret = double(monthly.mthret);
    monthly.retx = double(monthly.mthretx);
    monthly.me = abs(double(monthly.mthcap));
    monthly.price = abs(double(monthly.mthprc));
    monthly.shrout = double(monthly.shrout);
    monthly.volume = double(monthly.mthvol);

    keep = {'permno', 'permco', 'date', 'ret', 'retx', 'me', 'price', ...
        'shrout', 'volume'};
    monthly = monthly(:, keep);
    monthly.formation_date = dateshift( ...
        monthly.date - calmonths(1), 'end', 'month');
    monthly = scs_attach_security_info( ...
        monthly, securityPath, 'formation_date');
    usFlag = upper(strtrim(monthly.sec_usincflg));
    securityType = upper(strtrim(monthly.sec_securitytype));
    securitySubType = upper(strtrim(monthly.sec_securitysubtype));
    shareType = upper(strtrim(monthly.sec_sharetype));
    tradingStatus = upper(strtrim(monthly.sec_tradingstatusflg));
    assert(any(usFlag == "Y"), 'SCS:UnknownUSIncorporationCode', ...
        'Security history contains no USIncFlg=Y observations.');
    assert(any(securityType == "EQTY" & securitySubType == "COM"), ...
        'SCS:UnknownCommonEquityCodes', ...
        'Security history contains no EQTY/COM observations.');
    monthly.eligible = usFlag == "Y" & securityType == "EQTY" ...
        & securitySubType == "COM" & shareType == "NS" ...
        & tradingStatus == "A" & isfinite(monthly.me) & monthly.me > 0;
    [monthly.ff49, monthly.ff49_code] = scs_assign_ff49( ...
        monthly.sec_siccd, sicMap);
    monthly.ff49_code = lower(monthly.ff49_code);
    monthly.primaryexch = monthly.sec_primaryexch;
    monthly = sortrows(monthly, {'permno', 'date'});
    duplicate = findgroups(monthly.permno, monthly.date);
    assert(max(splitapply(@numel, monthly.permno, duplicate)) == 1, ...
        'SCS:DuplicateCRSPMonthly', ...
        'CRSP monthly contains duplicate PERMNO-month observations.');
end
