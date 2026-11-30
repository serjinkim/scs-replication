function tests = test_scs_calendar_lags
    tests = functiontests(localfunctions);
end


function testExactLagDoesNotBridgeMissingMonth(testCase)
    values = [10; 30; 40];
    groups = [1; 1; 1];
    monthKeys = [1; 3; 4];
    result = scs_group_lag(values, groups, 1, monthKeys);
    verifyTrue(testCase, isnan(result(2)));
    verifyEqual(testCase, result(3), 30);
end


function testCompoundWindowRequiresEveryCalendarMonth(testCase)
    returns = [0.10; 0.20; 0.30];
    groups = [1; 1; 1];
    completeKeys = [1; 2; 3];
    complete = scs_group_compound_return( ...
        returns, groups, 1, 2, completeKeys);
    verifyEqual(testCase, complete(3), (1.20 * 1.10) - 1, ...
        'AbsTol', 1e-14);

    missingKeys = [1; 3; 4];
    missing = scs_group_compound_return( ...
        returns, groups, 1, 2, missingKeys);
    verifyTrue(testCase, isnan(missing(3)));
end


function testRollingMinimumCount(testCase)
    values = [1; 3; 4];
    groups = [1; 1; 1];
    keys = [1; 3; 4];
    partial = scs_group_rolling_mean(values, groups, 1:3, keys, 1);
    complete = scs_group_rolling_mean(values, groups, 1:3, keys, 3);
    verifyEqual(testCase, partial(3), 2, 'AbsTol', 1e-14);
    verifyTrue(testCase, isnan(complete(3)));
end
