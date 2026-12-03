function [industryNumber, industryCode] = scs_assign_ff49(sic, mapping)
% Map SIC codes to FF49 industries using the Ken French SIC ranges.

    sic = double(sic(:));
    industryNumber = nan(size(sic));
    industryCode = strings(size(sic));
    for i = 1:height(mapping)
        match = sic >= mapping.sic_start(i) & sic <= mapping.sic_end(i);
        if any(match & isfinite(industryNumber))
            error('overlapping SIC ranges in FF49 map');
        end
        industryNumber(match) = mapping.industry_number(i);
        industryCode(match) = string(mapping.industry_code(i));
    end
end
