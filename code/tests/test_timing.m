function tests = test_timing
    tests = functiontests(localfunctions);
end


function testAsOfJoinStopsAtSourceEndpoint(testCase)
    left = table([1; 1], datetime({'2020-02-29'; '2020-04-30'}), ...
        'VariableNames', {'permno', 'date'});
    right = table([1; 2], datetime({'2020-01-31'; '2020-03-31'}), ...
        [10; 20], 'VariableNames', {'permno', 'public_date', 'value'});
    joined = scs_asof_join(left, right, 'date', 'public_date', ...
        {'value'}, 'x_', true);
    verifyEqual(testCase, joined.x_value(1), 10);
    verifyTrue(testCase, isnan(joined.x_value(2)));
    effectiveDated = scs_asof_join(left, right, 'date', 'public_date', ...
        {'value'}, 'x_');
    verifyEqual(testCase, effectiveDated.x_value(2), 10);
end
