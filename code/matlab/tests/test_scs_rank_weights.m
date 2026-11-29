function tests = test_scs_rank_weights
%TEST_SCS_RANK_WEIGHTS Synthetic tests for formation-date portfolio weights.
    tests = functiontests(localfunctions);
end


function setupOnce(testCase)
    testDirectory = fileparts(mfilename('fullpath'));
    portfolioDirectory = fullfile(fileparts(testDirectory), 'portfolios');
    addpath(portfolioDirectory, '-begin');
    testCase.TestData.portfolioDirectory = portfolioDirectory;
end


function teardownOnce(testCase)
    rmpath(testCase.TestData.portfolioDirectory);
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
