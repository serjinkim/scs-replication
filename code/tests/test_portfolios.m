function tests = test_portfolios
    tests = functiontests(localfunctions);
end


function testRankWeightsAreZeroCostAndUnitGross(testCase)
    signal = [1; 2; 3; 4];
    marketEquity = ones(4, 1);
    [weights, diagnostics] = scs_rank_weights( ...
        signal, marketEquity, true(4, 1), 0);
    verifyTrue(testCase, diagnostics.valid);
    verifyEqual(testCase, sum(weights), 0, 'AbsTol', 1e-14);
    verifyEqual(testCase, sum(abs(weights)), 1, 'AbsTol', 1e-14);
end


function testLegitimateZeroReturnIsPreserved(testCase)
    weights = [-0.5; 0.5];
    dailyReturns = [0.01, 0.01; -0.02, -0.02];
    result = scs_buy_and_hold_matrix(weights, dailyReturns);
    verifyEqual(testCase, result, zeros(2, 1), 'AbsTol', 1e-14);
end


function testInvalidNonlinearColumnsAreFlagged(testCase)
    base = [-0.5, 0; 0.5, 0];
    [~, ~, diagnostics] = scs_expand_nonlinear(base, {'a', 'b'});
    verifyTrue(testCase, diagnostics.valid_columns(1));
    verifyFalse(testCase, diagnostics.valid_columns(2));
    verifyGreaterThan(testCase, diagnostics.invalid_column_count, 0);
end


function testNonlinearTermsDoNotTradeUnavailableStocks(testCase)
    base = [-0.5, -0.5; 0, 0.25; 0.5, 0.25; 0, 0];
    available = logical([1, 1; 1, 1; 1, 1; 0, 0]);
    [expanded, ~] = scs_expand_nonlinear(base, {'a', 'b'}, available);
    interaction = expanded(:, 3);
    verifyEqual(testCase, interaction(4), 0);
    verifyEqual(testCase, sum(interaction), 0, 'AbsTol', 1e-14);
    verifyEqual(testCase, sum(abs(interaction)), 1, 'AbsTol', 1e-14);
end
