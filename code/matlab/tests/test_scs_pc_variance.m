function tests = test_scs_pc_variance
%TEST_SCS_PC_VARIANCE Synthetic tests for Appendix Table 3 calculations.
    tests = functiontests(localfunctions);
end


function setupOnce(testCase)
    testDirectory = fileparts(mfilename('fullpath'));
    matlabDirectory = fileparts(testDirectory);
    repository = fileparts(fileparts(matlabDirectory));
    validationDirectory = fullfile(matlabDirectory, 'validation');
    authorDirectory = fullfile(repository, 'scs-og-code');
    addpath(validationDirectory, '-begin');
    addpath(authorDirectory, '-begin');
    testCase.TestData.validationDirectory = validationDirectory;
    testCase.TestData.authorDirectory = authorDirectory;
end


function teardownOnce(testCase)
    rmpath(testCase.TestData.validationDirectory);
    rmpath(testCase.TestData.authorDirectory);
end


function testSharesSumAndMarketExposureIsRemoved(testCase)
    market = (-0.04:0.01:0.05)';
    idiosyncratic = [ ...
        0.01, -0.01, 0.00; ...
        -0.01, 0.00, 0.02; ...
        0.02, 0.01, -0.01; ...
        0.00, -0.02, 0.01; ...
        -0.02, 0.02, 0.00; ...
        0.01, 0.00, -0.02; ...
        -0.01, -0.01, 0.01; ...
        0.02, 0.01, 0.02; ...
        -0.02, 0.00, -0.01; ...
        0.00, 0.02, 0.00];
    returns = idiosyncratic + market * [0.5, -0.25, 1.2];

    [variance, cumulative, diagnostics] = ...
        scs_pc_variance(returns, market, false);

    verifySize(testCase, variance, [3, 1]);
    verifyEqual(testCase, cumulative(end), 100, 'AbsTol', 1e-10);
    verifyGreaterThanOrEqual(testCase, variance, zeros(3, 1));
    verifyLessThan(testCase, ...
        diagnostics.maximum_absolute_residual_market_beta, 1e-12);
    verifyFalse(testCase, diagnostics.devol_unconditionally);
end


function testUnconditionalVolatilityEqualizationPath(testCase)
    market = (-0.05:0.01:0.06)';
    base = [(1:12)', mod((1:12)', 5), (-1).^(1:12)'];
    returns = base / 100 + market * [0.2, 0.4, -0.3];

    [variance, cumulative, diagnostics] = ...
        scs_pc_variance(returns, market, true);

    verifyEqual(testCase, sum(variance), 100, 'AbsTol', 1e-10);
    verifyEqual(testCase, cumulative(end), 100, 'AbsTol', 1e-10);
    verifyTrue(testCase, diagnostics.devol_unconditionally);
end


function testNonbinaryDevolFlagFails(testCase)
    market = (-0.03:0.01:0.04)';
    returns = [(1:8)', (8:-1:1)'] / 100;
    verifyError(testCase, @() scs_pc_variance(returns, market, 2), ...
        'SCS:InvalidPCDevolFlag');
end
