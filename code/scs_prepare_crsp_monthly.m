function monthly = scs_prepare_crsp_monthly(path, securityPath, sicMap)
% Read CRSP CIZ monthly file, attach security info (exchange, SIC, share
% type) as of the prior month-end, and flag eligible US common stocks.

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
    monthly = sortrows(monthly, {'permno', 'date'});
    sameKey = [false; monthly.permno(2:end) == monthly.permno(1:end-1) ...
        & monthly.date(2:end) == monthly.date(1:end-1)];
    repeated = find(sameKey);
    fields = setdiff(keep, {'permno', 'date'}, 'stable');
    current = monthly{repeated, fields};
    previous = monthly{repeated - 1, fields};
    sameValues = current == previous | (isnan(current) & isnan(previous));
    conflict = find(~all(sameValues, 2), 1);
    if ~isempty(conflict)
        row = repeated(conflict);
        error('conflicting CRSP monthly rows for permno %d on %s in %s', ...
            monthly.permno(row), char(string(monthly.date(row), 'yyyy-MM-dd')), path);
    end
    if ~isempty(repeated)
        fprintf('CRSP monthly: dropped %d duplicate rows\n', numel(repeated));
        monthly(sameKey, :) = [];
    end
    monthly.formation_date = dateshift( ...
        monthly.date - calmonths(1), 'end', 'month');
    monthly = scs_attach_security_info( ...
        monthly, securityPath, 'formation_date');
    usFlag = upper(strtrim(monthly.sec_usincflg));
    securityType = upper(strtrim(monthly.sec_securitytype));
    securitySubType = upper(strtrim(monthly.sec_securitysubtype));
    shareType = upper(strtrim(monthly.sec_sharetype));
    tradingStatus = upper(strtrim(monthly.sec_tradingstatusflg));
    assert(any(usFlag == "Y"), 'no USIncFlg=Y rows in security info');
    assert(any(securityType == "EQTY" & securitySubType == "COM"), ...
        'no EQTY/COM rows in security info');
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
        'duplicate permno-month rows in CRSP monthly');
end
