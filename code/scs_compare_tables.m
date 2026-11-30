function scs_compare_tables(sources, targetPath, outputRoot)
%SCS_COMPARE_TABLES Printed Tables 1-4 next to every generated version.
%
% sources is an N-by-2 cell array {label, result folder}; each folder may
% contain table_01.csv ... table_04.csv. Missing tables are left blank.
% PC signs are arbitrary, so PC coefficients should be read in absolute
% value. Writes table_comparison.csv (Tables 1-3) and table4_comparison.csv.

    targets = readtable(targetPath, 'TextType', 'string');

    main = targets(targets.table_id <= 3, {'table_id', 'panel', 'dataset', ...
        'rank', 'factor_id', 'coefficient', 'absolute_t'});
    main.Properties.VariableNames(5:7) = ...
        {'published_factor', 'published_b', 'published_abs_t'};
    t4 = targets(targets.table_id == 4, {'dataset', 'benchmark', 'alpha', 'se'});
    t4.Properties.VariableNames(3:4) = {'published_alpha', 'published_se'};

    for s = 1:size(sources, 1)
        label = sources{s, 1};
        factor = strings(height(main), 1);
        [b, absT] = deal(nan(height(main), 1));
        for tableId = 1:3
            generated = read_if_exists(sources{s, 2}, tableId);
            if isempty(generated)
                continue
            end
            for i = find(main.table_id == tableId)'
                panel = char(main.panel(i));
                rank = main.rank(i);
                factor(i) = generated.(['panel_' panel '_factor'])(rank);
                b(i) = generated.(['panel_' panel '_b'])(rank);
                absT(i) = generated.(['panel_' panel '_abs_t'])(rank);
            end
        end
        main.([label '_factor']) = factor;
        main.([label '_b']) = b;
        main.([label '_abs_t']) = absT;

        [alpha, se] = deal(nan(height(t4), 1));
        generated = read_if_exists(sources{s, 2}, 4);
        if ~isempty(generated)
            for i = 1:height(t4)
                row = generated.sdf_factors == t4.dataset(i);
                if any(row)
                    alpha(i) = generated.([char(t4.benchmark(i)) '_alpha'])(row);
                    se(i) = generated.([char(t4.benchmark(i)) '_se'])(row);
                end
            end
        end
        t4.([label '_alpha']) = alpha;
        t4.([label '_se']) = se;
    end

    writetable(main, fullfile(outputRoot, 'table_comparison.csv'));
    writetable(t4, fullfile(outputRoot, 'table4_comparison.csv'));
end


function generated = read_if_exists(folder, tableId)
    generated = [];
    path = fullfile(folder, sprintf('table_%02d.csv', tableId));
    if isfile(path)
        generated = readtable(path, 'TextType', 'string');
    end
end
