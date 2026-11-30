function tests = test_scs_expand_nonlinear
    tests = functiontests(localfunctions);
end


function testCountOrderAndNormalization(testCase)
    base = [-0.5, -0.4; -0.5, 0.1; 0.5, 0.1; 0.5, 0.2];
    [expanded, names, diagnostics] = scs_expand_nonlinear(base, {'a', 'b'});
    verifyEqual(testCase, size(expanded, 2), 7);
    verifyEqual(testCase, diagnostics.expanded_count, 7);
    verifyEqual(testCase, names, ...
        {'r_a', 'r_b', 'rX_a__b', 'r2_a', 'r2_b', 'r3_a', 'r3_b'});
    valid = diagnostics.valid_columns;
    verifyLessThanOrEqual(testCase, max(abs(sum(expanded(:, valid), 1))), ...
        1e-12);
    verifyEqual(testCase, sum(abs(expanded(:, valid)), 1), ...
        ones(1, sum(valid)), 'AbsTol', 1e-12);
end
