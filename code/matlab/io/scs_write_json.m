function scs_write_json(path, value)
%SCS_WRITE_JSON Write a human-readable JSON result.

    folder = fileparts(path);
    if ~isempty(folder) && ~isfolder(folder)
        mkdir(folder);
    end
    encoded = jsonencode(value, 'PrettyPrint', true);
    fileId = fopen(path, 'w');
    assert(fileId >= 0, 'SCS:OutputOpenFailure', ...
        'Unable to open output file: %s', path);
    cleanup = onCleanup(@() fclose(fileId)); %#ok<NASGU>
    fprintf(fileId, '%s\n', encoded);
end
