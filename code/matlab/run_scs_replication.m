function manifest = run_scs_replication(inputRoot, outputRoot)
%RUN_SCS_REPLICATION Run author audit, scratch paper, and extension tracks.
%
% inputRoot is data/processed/managed_portfolios produced by
% prepare_scs_inputs. outputRoot defaults to results/final.

    repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    addpath(genpath(fullfile(repoRoot, 'code', 'matlab')));
    if nargin < 1 || isempty(inputRoot)
        inputRoot = fullfile(repoRoot, 'data', 'processed', ...
            'managed_portfolios');
    end
    if nargin < 2 || isempty(outputRoot)
        outputRoot = fullfile(repoRoot, 'results', 'final');
    end
    assert(isfolder(inputRoot), 'SCS:MissingPreparedInputs', ...
        'Prepared input directory does not exist: %s', inputRoot);
    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    config = jsondecode(fileread(fullfile(repoRoot, 'code', 'config', ...
        'replication.json')));
    preparation = jsondecode(fileread(fullfile(inputRoot, ...
        'preparation_manifest.json')));
    ff5Path = preparation.input_paths.ff5_daily;
    momentumPath = preparation.input_paths.momentum_daily;

    inputAudit = scs_compare_author_inputs(repoRoot, inputRoot, ...
        fullfile(outputRoot, 'input_audit'));
    authorCases = run_author_audit(repoRoot, outputRoot);
    paperCases = run_case_set(repoRoot, inputRoot, 'paper', ff5Path, ...
        momentumPath, config, fullfile(outputRoot, 'scratch_paper'));
    combinedCases = run_case_set(repoRoot, inputRoot, 'combined', ff5Path, ...
        momentumPath, config, fullfile(outputRoot, 'combined'));

    table4Root = fullfile(outputRoot, 'scratch_paper', 'table4_models');
    paperTable4Datasets = table4_datasets(inputRoot, 'paper', config);
    paperTable4 = scs_evaluate_oos_table(repoRoot, paperTable4Datasets, ...
        ff5Path, momentumPath, '2004-12-31', table4Root);
    scs_write_main_outputs(paperCases, fullfile(outputRoot, ...
        'scratch_paper'), paperTable4);

    extensionRoot = fullfile(outputRoot, 'extension_oos');
    extensionDatasets = table4_datasets(inputRoot, ...
        'frozen_extended', config);
    extensionTable = scs_evaluate_oos_table(repoRoot, extensionDatasets, ...
        ff5Path, momentumPath, config.paper_end, ...
        fullfile(extensionRoot, 'models'));
    if ~isfolder(extensionRoot)
        mkdir(extensionRoot);
    end
    writetable(extensionTable, fullfile(extensionRoot, ...
        'post_2017_frozen_oos.csv'));
    scs_write_main_outputs(combinedCases, fullfile(outputRoot, 'combined'), []);

    comparison = build_comparison(authorCases, paperCases, combinedCases);
    writetable(comparison, fullfile(outputRoot, 'comparison_summary.csv'));
    manifest = struct();
    manifest.schema_version = 1;
    manifest.status = 'completed';
    manifest.paper_end = config.paper_end;
    manifest.extension_start = config.extension_start;
    manifest.latest_input_date = preparation.last_managed_date;
    manifest.output_root = char(outputRoot);
    manifest.author_cases = fieldnames(authorCases);
    manifest.scratch_cases = fieldnames(paperCases);
    manifest.input_audit = inputAudit;
    manifest.completed_at_utc = char(datetime('now', 'TimeZone', 'UTC', ...
        'Format', 'yyyy-MM-dd''T''HH:mm:ssXXX'));
    scs_write_json(fullfile(outputRoot, 'run_manifest.json'), manifest);
end


function cases = run_author_audit(repoRoot, outputRoot)
    ids = {'ff25_daily_l1l2_raw', 'ff25_daily_l1l2_pc', ...
        'anomaly50_daily_l1l2_raw', 'anomaly50_daily_l1l2_pc'};
    names = {'ff25_raw', 'ff25_pc', 'anomaly50_raw', 'anomaly50_pc'};
    authorRoot = fullfile(outputRoot, 'author_audit');
    if ~isfolder(authorRoot)
        mkdir(authorRoot);
    end
    cases = struct();
    for i = 1:numel(ids)
        matPath = fullfile(authorRoot, [ids{i} '.mat']);
        if isfile(matPath)
            cached = load(matPath, 'report');
            report = cached.report;
        else
            report = run_author_l1l2_benchmark(ids{i}, repoRoot, ...
                fullfile(authorRoot, [ids{i} '.json']));
            save(matPath, 'report', '-v7.3');
        end
        item.id = ids{i};
        item.model = report.result;
        item.input = report.input;
        cases.(names{i}) = item;
    end
end


function cases = run_case_set(repoRoot, inputRoot, variant, ff5Path, ...
        momentumPath, config, outputRoot)
    datasets = {'ff25', 'anomaly50', 'wfr80', 'anomaly1375', 'wfr3400'};
    cases = struct();
    for i = 1:numel(datasets)
        dataset = datasets{i};
        path = fullfile(inputRoot, ...
            ['managed_portfolios_' dataset '_d_' variant '.csv']);
        assert(isfile(path), 'SCS:MissingPreparedDataset', ...
            'Prepared dataset is missing: %s', path);
        if strcmp(dataset, 'ff25')
            kfold = 3;
            devol = true;
        else
            kfold = config.scratch_samples.(dataset).kfold;
            devol = false;
        end
        for rotate = [false, true]
            suffix = 'raw';
            if rotate
                suffix = 'pc';
            end
            id = [dataset '_' variant '_' suffix];
            specification = struct('id', id, 'gridsize', 100, ...
                'rotate_pc', rotate, 'devol', devol, 'kfold', kfold, ...
                'paper_end', '', 'train_end', '');
            resultPath = fullfile(outputRoot, 'models', [id '.mat']);
            if isfile(resultPath)
                cached = load(resultPath, 'result');
                result = cached.result;
            else
                result = scs_run_l1l2_case(repoRoot, path, ff5Path, ...
                    momentumPath, specification, resultPath);
            end
            cases.([dataset '_' suffix]) = result;
        end
    end
end


function datasets = table4_datasets(inputRoot, variant, config)
    ids = {'anomaly50', 'wfr80', 'anomaly1375'};
    datasets = struct('id', {}, 'path', {}, 'kfold', {});
    for i = 1:numel(ids)
        datasets(i).id = ids{i};
        datasets(i).path = fullfile(inputRoot, ...
            ['managed_portfolios_' ids{i} '_d_' variant '.csv']);
        datasets(i).kfold = config.scratch_samples.(ids{i}).kfold;
    end
end


function output = build_comparison(author, paper, combined)
    ids = {'ff25_raw', 'ff25_pc', 'anomaly50_raw', 'anomaly50_pc'};
    output = table();
    for i = 1:numel(ids)
        id = ids{i};
        authorObjective = author.(id).model.l2.optimal.objective;
        authorKappa = author.(id).model.l2.optimal.kappa;
        scratchObjective = paper.(id).model.l2.optimal.objective;
        scratchKappa = paper.(id).model.l2.optimal.kappa;
        combinedObjective = combined.(id).model.l2.optimal.objective;
        combinedKappa = combined.(id).model.l2.optimal.kappa;
        row = table(string(id), authorObjective, authorKappa, ...
            scratchObjective, scratchKappa, combinedObjective, ...
            combinedKappa, 'VariableNames', {'case_id', ...
            'author_l2_oos_r2', 'author_kappa', 'scratch_l2_oos_r2', ...
            'scratch_kappa', 'combined_l2_oos_r2', 'combined_kappa'});
        output = [output; row]; %#ok<AGROW>
    end
end
