function tests = test_scs_rank_weights
%TEST_SCS_RANK_WEIGHTS Synthetic tests for formation-date portfolio weights.
    tests = functiontests(localfunctions);
end


function setupOnce(testCase)
    testDirectory = fileparts(mfilename('fullpath'));
    matlabDirectory = fileparts(testDirectory);
    portfolioDirectory = fullfile(matlabDirectory, 'portfolios');
    characteristicDirectory = fullfile(matlabDirectory, 'characteristics');
    addpath(portfolioDirectory, '-begin');
    addpath(characteristicDirectory, '-begin');
    testCase.TestData.portfolioDirectory = portfolioDirectory;
    testCase.TestData.characteristicDirectory = characteristicDirectory;
end


function teardownOnce(testCase)
    rmpath(testCase.TestData.portfolioDirectory);
    rmpath(testCase.TestData.characteristicDirectory);
end


function testDistinctSignals(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [1; 2; 3], [100; 100; 100], true(3, 1), 0);
    verifyEqual(testCase, weights, [-0.5; 0; 0.5], 'AbsTol', 1e-14);
    verifyTrue(testCase, diagnostics.valid);
    verifyEqual(testCase, diagnostics.net_weight, 0, 'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.gross_weight, 1, 'AbsTol', 1e-14);
end


function testAverageRanksForTies(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [1; 1; 3; 4], ones(4, 1), true(4, 1), 0);
    expected = [-0.25; -0.25; 0.125; 0.375];
    verifyEqual(testCase, weights, expected, 'AbsTol', 1e-14);
    verifyTrue(testCase, diagnostics.valid);
end


function testMissingSignalGetsZeroWeight(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [1; NaN; 3], ones(3, 1), true(3, 1), 0);
    verifyEqual(testCase, weights, [-0.5; 0; 0.5], 'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.missing_signal_count, 1);
end


function testMarketCapScreenUsesAggregateUniverse(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [1; 2; 3], [1000; 0.05; 1000], true(3, 1), 0.0001);
    verifyEqual(testCase, weights, [-0.5; 0; 0.5], 'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.excluded_small_count, 1);
    verifyEqual(testCase, diagnostics.market_cap_threshold, ...
        0.200005, 'AbsTol', 1e-14);
end


function testConstantSignalReturnsInvalidZeroPortfolio(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [2; 2; 2], ones(3, 1), true(3, 1), 0);
    verifyEqual(testCase, weights, zeros(3, 1));
    verifyFalse(testCase, diagnostics.valid);
    verifyEqual(testCase, diagnostics.invalid_reason, ...
        'no_cross_sectional_variation');
end


function testUniverseMaskIsAppliedBeforeMarketAggregate(testCase)
    [weights, diagnostics] = scs_rank_weights( ...
        [1; 2; 3], [100; 1e9; 100], [true; false; true], 0.0001);
    verifyEqual(testCase, weights, [-0.5; 0; 0.5], 'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.aggregate_market_equity, 200);
end


function testBuyAndHoldDriftsWithoutRenormalizing(testCase)
    initial = [-0.5; 0.5];
    daily = [0.10, 0.20; 0, 0.10];
    [portfolioReturns, endingHoldings, diagnostics] = ...
        scs_buy_and_hold_period(initial, daily);
    verifyEqual(testCase, portfolioReturns, [0.05; 0.06], ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, endingHoldings, [-0.55; 0.66], ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.ending_net, 0.11, ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.accounting_residual, 0, ...
        'AbsTol', 1e-14);
end


function testMissingReturnForZeroHoldingIsIgnored(testCase)
    initial = [-0.5; 0; 0.5];
    daily = [0.10, NaN, 0.20];
    [portfolioReturns, endingHoldings] = ...
        scs_buy_and_hold_period(initial, daily);
    verifyEqual(testCase, portfolioReturns, 0.05, 'AbsTol', 1e-14);
    verifyEqual(testCase, endingHoldings, [-0.55; 0; 0.60], ...
        'AbsTol', 1e-14);
end


function testMissingReturnForHeldStockFails(testCase)
    initial = [-0.5; 0.5];
    daily = [NaN, 0.10];
    verifyError(testCase, ...
        @() scs_buy_and_hold_period(initial, daily), ...
        'SCS:MissingHeldReturn');
end


function testMinusOneReturnClosesPosition(testCase)
    initial = [-0.5; 0.5];
    daily = [0, -1; 0.10, NaN];
    [portfolioReturns, endingHoldings] = ...
        scs_buy_and_hold_period(initial, daily);
    verifyEqual(testCase, portfolioReturns, [-0.5; -0.05], ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, endingHoldings, [-0.55; 0], ...
        'AbsTol', 1e-14);
end


function testNonlinearExpansionCountNamesAndValues(testCase)
    base = [-0.5, 0.5; 0, -0.5; 0.5, 0];
    [expanded, names, diagnostics] = ...
        scs_expand_nonlinear(base, {'a', 'b'});
    verifySize(testCase, expanded, [3, 7]);
    verifyEqual(testCase, names, ...
        {'r_a', 'r_b', 'rX_a__b', 'r2_a', 'r2_b', 'r3_a', 'r3_b'});
    verifyEqual(testCase, expanded(:, 3), [-0.5; 0.25; 0.25], ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, expanded(:, 4), [0.25; -0.5; 0.25], ...
        'AbsTol', 1e-14);
    verifyEqual(testCase, diagnostics.expanded_count, 7);
    verifyEqual(testCase, diagnostics.interaction_count, 1);
end


function testNonlinearExpansionPaperCounts(testCase)
    base50 = zeros(2, 50);
    ids50 = arrayfun(@(value) sprintf('x%d', value), ...
        1:50, 'UniformOutput', false);
    [expanded50, ~, diagnostics50] = ...
        scs_expand_nonlinear(base50, ids50);
    verifySize(testCase, expanded50, [2, 1375]);
    verifyEqual(testCase, diagnostics50.expanded_count, 1375);

    base80 = zeros(1, 80);
    ids80 = arrayfun(@(value) sprintf('x%d', value), ...
        1:80, 'UniformOutput', false);
    [expanded80, ~, diagnostics80] = ...
        scs_expand_nonlinear(base80, ids80);
    verifySize(testCase, expanded80, [1, 3400]);
    verifyEqual(testCase, diagnostics80.expanded_count, 3400);
end
