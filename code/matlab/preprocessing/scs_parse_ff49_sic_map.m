function mapping = scs_parse_ff49_sic_map(path)
%SCS_PARSE_FF49_SIC_MAP Parse Ken French's Siccodes49 definition file.

    text = fileread(path);
    lines = splitlines(string(text));
    industryNumber = nan;
    industryCode = "";
    records = struct('industry_number', {}, 'industry_code', {}, ...
        'sic_start', {}, 'sic_end', {});
    for i = 1:numel(lines)
        header = regexp(lines(i), ...
            '^\s*(\d+)\s+([A-Za-z0-9]+)\s+', 'tokens', 'once');
        if ~isempty(header)
            industryNumber = str2double(header{1});
            industryCode = string(header{2});
            continue
        end
        range = regexp(lines(i), '^\s*(\d{3,4})-(\d{3,4})\s+', ...
            'tokens', 'once');
        if isempty(range)
            continue
        end
        assert(isfinite(industryNumber) && industryCode ~= "", ...
            'SCS:MalformedFF49Map', ...
            'SIC range appeared before an industry header in %s.', path);
        record.industry_number = industryNumber;
        record.industry_code = industryCode;
        record.sic_start = str2double(range{1});
        record.sic_end = str2double(range{2});
        records(end + 1) = record; %#ok<AGROW>
    end
    assert(~isempty(records), 'SCS:EmptyFF49Map', ...
        'No SIC ranges were parsed from %s.', path);
    mapping = struct2table(records);
end
