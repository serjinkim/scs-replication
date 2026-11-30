function path = scs_find_input(root, fileName)
%SCS_FIND_INPUT Resolve one required input below a data root.

    root = char(root);
    fileName = char(fileName);
    assert(isfolder(root), 'SCS:MissingDataRoot', ...
        'Data root does not exist: %s', root);

    matches = dir(fullfile(root, '**', fileName));
    matches = matches(~[matches.isdir]);
    matches = matches(~startsWith({matches.name}, '._'));
    if isempty(matches)
        error('SCS:MissingInput', ...
            'Required input %s was not found below %s.', fileName, root);
    end
    if numel(matches) > 1
        locations = strjoin(arrayfun(@(item) fullfile(item.folder, item.name), ...
            matches, 'UniformOutput', false), newline);
        error('SCS:AmbiguousInput', ...
            'Found multiple copies of %s:%s%s', fileName, newline, locations);
    end
    path = fullfile(matches(1).folder, matches(1).name);
end
