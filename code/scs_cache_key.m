function key = scs_cache_key(paths, specification)
%SCS_CACHE_KEY Describe every input and setting that makes a result reusable.

    paths = cellstr(string(paths));
    files = struct('path', {}, 'bytes', {}, 'modified', {});
    for i = 1:numel(paths)
        details = dir(paths{i});
        assert(numel(details) == 1, 'SCS:CacheInputMissing', ...
            'Cannot identify cache input: %s', paths{i});
        files(i).path = char(paths{i});
        files(i).bytes = details.bytes;
        files(i).modified = details.datenum;
    end
    key.files = files;
    key.specification = orderfields(specification);
    codeRoot = fileparts(mfilename('fullpath'));
    repoRoot = fileparts(codeRoot);
    implementation = [dir(fullfile(codeRoot, '*.m')); ...
        dir(fullfile(codeRoot, 'author_compat', '*.m')); ...
        dir(fullfile(repoRoot, 'scs-og-code', '*.m'))];
    [~, order] = sort(fullfile({implementation.folder}, ...
        {implementation.name}));
    implementation = implementation(order);
    key.implementation = struct('path', {}, 'bytes', {}, 'modified', {});
    for i = 1:numel(implementation)
        key.implementation(i).path = fullfile( ...
            implementation(i).folder, implementation(i).name);
        key.implementation(i).bytes = implementation(i).bytes;
        key.implementation(i).modified = implementation(i).datenum;
    end
end
