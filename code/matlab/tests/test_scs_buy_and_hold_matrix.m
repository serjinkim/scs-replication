function tests = test_scs_buy_and_hold_matrix
    tests = functiontests(localfunctions);
end


function testMatchesSinglePortfolioHelper(testCase)
    weights = [-0.5; 0.5];
    returns = [0.10, 0.00; 0.00, 0.10];
    matrixResult = scs_buy_and_hold_matrix(weights, returns);
    singleResult = scs_buy_and_hold_period(weights, returns);
    verifyEqual(testCase, matrixResult, singleResult, 'AbsTol', 1e-14);
end


function testManyPortfolios(testCase)
    weights = [-0.5, 0.5; 0.5, -0.5];
    returns = [0.10, 0.00; 0.00, 0.10];
    result = scs_buy_and_hold_matrix(weights, returns);
    verifyEqual(testCase, result(:, 1), ...
        scs_buy_and_hold_period(weights(:, 1), returns), 'AbsTol', 1e-14);
    verifyEqual(testCase, result(:, 2), ...
        scs_buy_and_hold_period(weights(:, 2), returns), 'AbsTol', 1e-14);
end
