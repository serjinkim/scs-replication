function [industryNumber, industryCode] = scs_assign_ff49(sic, mapping)
%SCS_ASSIGN_FF49 Assign SIC codes using the supplied Ken French map.

    sic = double(sic(:));
    industryNumber = nan(size(sic));
    industryCode = strings(size(sic));
    for i = 1:height(mapping)
        match = sic >= mapping.sic_start(i) & sic <= mapping.sic_end(i);
        if any(match & isfinite(industryNumber))
            error('SCS:OverlappingFF49Ranges', ...
                'SIC mapping contains overlapping ranges.');
        end
        industryNumber(match) = mapping.industry_number(i);
        industryCode(match) = string(mapping.industry_code(i));
    end
end
