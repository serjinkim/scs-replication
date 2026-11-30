function linked = scs_apply_ccm_links(data, links, dateVariable, config)
%SCS_APPLY_CCM_LINKS Map GVKEY observations to effective-dated PERMNOs.

    scs_require_columns(data, {'gvkey', dateVariable}, 'Compustat table');
    scs_require_columns(links, {'gvkey', 'lpermno', 'linkdt', 'linkenddt', ...
        'linktype', 'linkprim'}, 'CCM link history');
    data.(dateVariable) = scs_parse_date(data.(dateVariable), dateVariable);
    links.linkdt = parse_link_date(links.linkdt, false);
    links.linkenddt = parse_link_date(links.linkenddt, true);
    links = links(ismember(upper(string(links.linktype)), ...
        upper(string(config.allowed_link_types))) & ...
        ismember(upper(string(links.linkprim)), ...
        upper(string(config.allowed_primary_links))), :);

    data.scs_row_id = (1:height(data))';
    joined = innerjoin(data, links, 'Keys', 'gvkey');
    observationDate = joined.(dateVariable);
    valid = joined.linkdt <= observationDate ...
        & (isnat(joined.linkenddt) | joined.linkenddt >= observationDate);
    joined = joined(valid, :);
    joined.permno = double(joined.lpermno);
    joined = sortrows(joined, {'scs_row_id', 'permno'});

    [group, rowId] = findgroups(joined.scs_row_id);
    uniquePermnos = splitapply(@(x) numel(unique(x)), joined.permno, group);
    ambiguous = rowId(uniquePermnos > 1);
    if ~isempty(ambiguous)
        error('SCS:AmbiguousCCMLink', ...
            ['CCM produced multiple PERMNOs for %d Compustat observations. ' ...
             'No unsupported tie-break is applied. First source row: %d.'], ...
            numel(ambiguous), ambiguous(1));
    end
    [~, keep] = unique(joined.scs_row_id, 'stable');
    linked = joined(keep, :);
end


function values = parse_link_date(values, openEnded)
    text = strtrim(string(values));
    missing = ismissing(text) | text == "" | text == "." ...
        | upper(text) == "E";
    values = NaT(size(text));
    if any(~missing)
        values(~missing) = scs_parse_date(text(~missing), 'CCM link date');
    end
    if ~openEnded
        values(missing) = datetime(1900, 1, 1);
    end
end
