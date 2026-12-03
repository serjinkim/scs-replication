function scs_write_json(path, value)
% Write a struct to a pretty-printed JSON file.

    folder = fileparts(path);
    if ~isempty(folder) && ~isfolder(folder)
        mkdir(folder);
    end
    encoded = jsonencode(value, 'PrettyPrint', true);
    fileId = fopen(path, 'w');
    assert(fileId >= 0, 'cannot open %s', path);
    cleanup = onCleanup(@() fclose(fileId));
    fprintf(fileId, '%s\n', encoded);
end
