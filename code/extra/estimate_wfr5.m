function estimate_wfr5()
% SCS estimates for the rebuilt WFR80 / WFR3400 (5% screen).
% Needs outputs/wfr5/inputs/ and coverage.csv (build_wfr5_returns);
% writes outputs/wfr5/results/
run_family('wfr5',{'wfr80','wfr3400'},'later_through_2017');
end
function run_family(family,candidates,baseline)
% Estimate the baseline (through 2017), combined, new-only and post-2017
% frozen samples for the datasets in candidates. The sample start is the
% first date in coverage.csv. Output under outputs/<family>/results/.

    repoRoot = '.';
    addpath(fullfile(repoRoot, 'code'));
    root=fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'outputs',family); inputRoot=fullfile(root,'inputs');
    outputRoot=fullfile(root,'results');
    authorRoot = fullfile(repoRoot, 'results', 'author');
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    config = scs_config();
    rawRoot = fullfile(repoRoot, 'data', 'raw');
    ff5Path = scs_find_input(rawRoot, config.file_names.ff5_daily);
    momentumPath = scs_find_input(rawRoot, config.file_names.momentum_daily);
    coverage = readtable(fullfile(fileparts(inputRoot),'coverage.csv'),'TextType','string');
    for i=1:numel(candidates)
        id=candidates{i};
        row=coverage.dataset==string(id) & coverage.variant==string(baseline);
        if ~any(row), continue; end
        cfgDate=datestr(datetime(coverage.first_date(row)),'yyyy-mm-dd');
        config.samples.(id).paper_start = cfgDate;
    end
    complete = false(size(candidates));
    variants = {baseline, 'combined', 'frozen_extended'};
    for i = 1:numel(candidates)
        complete(i) = all(cellfun(@(variant) isfile(fullfile(inputRoot, ...
            ['managed_portfolios_' candidates{i} '_d_' variant '.csv'])), variants));
    end
    config.available_datasets = candidates(complete);
    assert(~isempty(config.available_datasets), ...
        'no dataset has all three input files');
    fprintf('datasets: %s\n', ...
        strjoin(config.available_datasets, ', '));
    folder = @(name) fullfile(outputRoot, name);

    % baseline sample, with Table 4 (train through 2004, test 2005-2017)
    paper = run_case_set(repoRoot, inputRoot, baseline, '', ff5Path, ...
        momentumPath, config, folder(baseline));
    table4 = [];
    paperTable4 = table4_datasets(inputRoot, baseline, config);
    if ~isempty(paperTable4)
        table4 = scs_evaluate_oos_table(repoRoot, paperTable4, ff5Path, ...
            momentumPath, '2004-12-31', fullfile(folder(baseline), 'table4_models'));
    end
    write_wfr5_results(paper, folder(baseline), table4);

    % combined sample and the new sample alone
    combined = run_case_set(repoRoot, inputRoot, 'combined', '', ff5Path, ...
        momentumPath, config, folder('combined'));
    write_wfr5_results(combined, folder('combined'), []);
    newOnly = run_case_set(repoRoot, inputRoot, 'combined', ...
        config.extension_start, ff5Path, momentumPath, config, ...
        folder('new_only'));
    write_wfr5_results(newOnly, folder('new_only'), []);

    % post-2017 OOS with everything frozen at Dec 2017
    frozen = folder('post2017_frozen');
    frozenTable4 = table4_datasets(inputRoot, 'frozen_extended', config);
    if ~isempty(frozenTable4)
        table4Frozen = scs_evaluate_oos_table(repoRoot, frozenTable4, ff5Path, ...
            momentumPath, config.paper_end, fullfile(frozen, 'models'));
        writetable(table4Frozen, fullfile(frozen, 'table_04.csv'));
    end
    scs_evaluate_frozen_r2(repoRoot, ...
        table4_datasets(inputRoot, 'frozen_extended', config, true), ...
        ff5Path, momentumPath, config.paper_end, frozen);

    % kappa and CV R2 across samples
    writetable(sample_comparison(paper, combined, newOnly), ...
        fullfile(outputRoot, 'sample_comparison.csv'));
end


function cases = run_case_set(repoRoot, inputRoot, variant, sampleStart, ...
        ff5Path, momentumPath, config, outputRoot)
    datasets = config.available_datasets;
    cases = struct();
    for i = 1:numel(datasets)
        dataset = datasets{i};
        path = fullfile(inputRoot, ...
            ['managed_portfolios_' dataset '_d_' variant '.csv']);
        for rotate = [false, true]
            suffix = 'raw';
            if rotate
                suffix = 'pc';
            end
            specification = struct('cache_version', config.cache_version, ...
                'id', [dataset '_' suffix], 'gridsize', 100, ...
                'rotate_pc', rotate, 'devol', strcmp(dataset, 'ff25'), ...
                'kfold', config.samples.(dataset).kfold, ...
                'paper_end', '', 'train_end', '', ...
                'sample_start', sampleStart, ...
                'expected_assets', config.samples.(dataset).factor_count, ...
                'expected_start_month', config.samples.(dataset).paper_start, ...
                'expected_end_month', '');
            if ismember(variant, {'paper','later_through_2017'})
                specification.expected_end_month = config.paper_end;
            end
            resultPath = fullfile(outputRoot, 'models', ...
                [specification.id '.mat']);
            key = scs_cache_key({path, ff5Path, momentumPath}, specification);
            result = [];
            if isfile(resultPath)
                cached = load(resultPath, 'result');
                if isfield(cached.result, 'cache_key') ...
                        && isequaln(cached.result.cache_key, key)
                    result = cached.result;
                end
            end
            fprintf('estimating %s in %s\n',specification.id,outputRoot);
            if isempty(result)
                result = scs_run_l1l2_case(repoRoot, path, ff5Path, ...
                    momentumPath, specification, resultPath);
            end
            cases.([dataset '_' suffix]) = result;
        end
    end
end


function datasets = table4_datasets(inputRoot, variant, config, allFive)
% Table 4 uses anomaly50, wfr80 and anomaly1375; the post-2017 R2
% uses all five.
    ids = {'anomaly50', 'wfr80', 'anomaly1375'};
    if nargin >= 4 && allFive
        ids = {'ff25', 'anomaly50', 'wfr80', 'anomaly1375', 'wfr3400'};
    end
    ids = intersect(ids, config.available_datasets, 'stable');
    datasets = struct([]);
    for i = 1:numel(ids)
        datasets(i).id = ids{i};
        datasets(i).path = fullfile(inputRoot, ...
            ['managed_portfolios_' ids{i} '_d_' variant '.csv']);
        datasets(i).kfold = config.samples.(ids{i}).kfold;
        datasets(i).factor_count = config.samples.(ids{i}).factor_count;
        datasets(i).paper_start = config.samples.(ids{i}).paper_start;
        datasets(i).paper_end = '';
        if ismember(variant, {'paper','later_through_2017'})
            datasets(i).paper_end = config.paper_end;
        end
        datasets(i).cache_version = config.cache_version;
    end
end


function output = sample_comparison(paper, combined, newOnly)
% L2 kappa and CV R2 in each sample.
    ids = fieldnames(paper);
    samples = {paper, combined, newOnly};
    names = {'paper', 'combined', 'new_only'};
    output = table(string(ids), 'VariableNames', {'case'});
    for s = 1:3
        r2 = cellfun(@(id) samples{s}.(id).model.l2.optimal.objective, ids);
        kappa = cellfun(@(id) samples{s}.(id).model.l2.optimal.kappa, ids);
        output.([names{s} '_l2_oos_r2']) = r2;
        output.([names{s} '_kappa']) = kappa;
    end
end
