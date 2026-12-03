function path = scs_find_input(root, fileName)
% Find fileName anywhere below root; error if missing or found twice.

    root = char(root);
    fileName = char(fileName);
    assert(isfolder(root), 'data folder not found: %s', root);

    % use an unzipped copy (no .gz) if there is one; some MATLAB
    % versions can't read .csv.gz directly
    matches = [];
    if endsWith(fileName, '.gz')
        matches = find_matches(root, extractBefore(fileName, ...
            strlength(fileName) - 2));
    end
    if isempty(matches)
        matches = find_matches(root, fileName);
    end
    if isempty(matches)
        error('%s not found under %s', fileName, root);
    end
    if numel(matches) > 1
        locations = strjoin(arrayfun(@(item) fullfile(item.folder, item.name), ...
            matches, 'UniformOutput', false), newline);
        error('found more than one %s:%s%s', fileName, newline, locations);
    end
    path = fullfile(matches(1).folder, matches(1).name);
end


function matches = find_matches(root, fileName)
    matches = dir(fullfile(root, '**', fileName));
    matches = matches(~[matches.isdir]);
    matches = matches(~startsWith({matches.name}, '._'));
end
