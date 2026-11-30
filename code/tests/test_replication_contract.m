function tests = test_replication_contract
    tests = functiontests(localfunctions);
end


function testZeroFactorReturnLoadsButMissingReturnFails(testCase)
    folder = tempname;
    mkdir(folder);
    cleanup = onCleanup(@() rmdir(folder, 's')); %#ok<NASGU>
    path = fullfile(folder, 'managed.csv');
    data = table(["01/02/2020"; "01/03/2020"], [0.01; -0.01], ...
        [0; 0], [0; 0.02], 'VariableNames', ...
        {'date', 'rme', 're_ew', 'r_test'});
    writetable(data, path);
    specification.expected_assets = 1;
    [~, returns] = scs_load_managed_strict(path, specification);
    verifyEqual(testCase, returns(1), 0);
    data.r_test(1) = nan;
    writetable(data, path);
    verifyError(testCase, @() scs_load_managed_strict( ...
        path, specification), 'SCS:IncompleteManagedInput');
end


function testCacheKeyIncludesSpecification(testCase)
    folder = tempname;
    mkdir(folder);
    cleanup = onCleanup(@() rmdir(folder, 's')); %#ok<NASGU>
    path = fullfile(folder, 'input.txt');
    file = fopen(path, 'w');
    fprintf(file, 'input');
    fclose(file);
    first = scs_cache_key({path}, struct('rotate_pc', false));
    second = scs_cache_key({path}, struct('rotate_pc', true));
    verifyNotEqual(testCase, first.specification.rotate_pc, ...
        second.specification.rotate_pc);
end
