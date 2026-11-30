function compatRoot = scs_ensure_author_compat(repoRoot)
%SCS_ENSURE_AUTHOR_COMPAT Build the minimal patched L1/L2 entry point.

    compatRoot = fullfile(repoRoot, 'data', 'interim', 'author_compat');
    compatFile = fullfile(compatRoot, 'SCS_L1L2est.m');
    if isfile(compatFile)
        return
    end
    builder = fullfile(repoRoot, 'code', 'python', ...
        'build_author_compat.py');
    original = pwd;
    cleanup = onCleanup(@() cd(original)); %#ok<NASGU>
    cd(repoRoot);
    [status, output] = system(sprintf('python3 "%s"', builder));
    if status ~= 0
        [status, output] = system(sprintf('python "%s"', builder));
    end
    assert(status == 0 && isfile(compatFile), 'SCS:CompatBuildFailed', ...
        'Unable to build the L1/L2 compatibility copy:\n%s', output);
end
