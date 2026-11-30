function scs_write_results(cases, outputRoot, table4)
%SCS_WRITE_RESULTS Save Main Paper Figures 1-8 and Tables 1-4.
%
% Each figure/table is written when its cases are present, so the bundled
% author data (FF25 and 50 anomalies only) produce Figures 1-4 and Table 1.

    if ~isfolder(outputRoot)
        mkdir(outputRoot);
    end
    if has(cases, {'ff25_raw', 'ff25_pc'})
        write_contour_pair(cases.ff25_raw, cases.ff25_pc, ...
            'Fama-French 25 portfolios', fullfile(outputRoot, 'figure_01'));
        write_selection(cases.ff25_raw, cases.ff25_pc, ...
            'Fama-French 25 portfolios', fullfile(outputRoot, 'figure_02'));
    end
    if has(cases, {'anomaly50_raw', 'anomaly50_pc'})
        write_contour_pair(cases.anomaly50_raw, cases.anomaly50_pc, ...
            '50 anomaly portfolios', fullfile(outputRoot, 'figure_03'));
        write_selection(cases.anomaly50_raw, cases.anomaly50_pc, ...
            '50 anomaly portfolios', fullfile(outputRoot, 'figure_04'));
        write_coefficient_table(cases.anomaly50_raw, cases.anomaly50_pc, ...
            fullfile(outputRoot, 'table_01.csv'));
    end
    if has(cases, {'wfr80_raw', 'wfr80_pc'})
        write_contour_pair(cases.wfr80_raw, cases.wfr80_pc, ...
            'WFR portfolios', fullfile(outputRoot, 'figure_05'));
        write_selection(cases.wfr80_raw, cases.wfr80_pc, ...
            'WFR portfolios', fullfile(outputRoot, 'figure_06'));
        write_coefficient_table(cases.wfr80_raw, cases.wfr80_pc, ...
            fullfile(outputRoot, 'table_02.csv'));
    end
    if has(cases, {'anomaly1375_raw', 'anomaly1375_pc', ...
            'wfr3400_raw', 'wfr3400_pc'})
        write_interaction_contours(cases, fullfile(outputRoot, 'figure_07'));
        write_interaction_sparsity(cases, fullfile(outputRoot, 'figure_08'));
        write_coefficient_table(cases.anomaly1375_pc, cases.wfr3400_pc, ...
            fullfile(outputRoot, 'table_03.csv'));
    end
    if nargin >= 3 && ~isempty(table4)
        writetable(table4, fullfile(outputRoot, 'table_04.csv'));
    end

    % Independent L2 recomputation (scs_l2_check) for every case.
    ids = fieldnames(cases);
    checks = cellfun(@(id) cases.(id).model.l2.check, ids, ...
        'UniformOutput', false);
    writetable([table(string(ids), 'VariableNames', {'case'}), ...
        struct2table(vertcat(checks{:}))], fullfile(outputRoot, 'l2_check.csv'));
end


function value = has(cases, ids)
    value = all(isfield(cases, ids));
end


function write_contour_pair(raw, pc, titleText, basePath)
    figureHandle = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1100, 450]);
    cleanup = onCleanup(@() close(figureHandle)); %#ok<NASGU>
    subplot(1, 2, 1);
    plot_contour(raw);
    title(['Raw ' titleText]);
    subplot(1, 2, 2);
    plot_contour(pc);
    title(['PCs of ' titleText]);
    save_figure(figureHandle, basePath);
end


function plot_contour(caseResult)
    model = caseResult.model;
    contourf(model.l2.kappa_grid, model.l1l2.nonzero_grid, ...
        max(model.l1l2.cv_objective', -0.1), 20, 'LineStyle', 'none');
    set(gca, 'XScale', 'log', 'YScale', 'log');
    xlabel('Root expected SR^2 (kappa)');
    ylabel('Nonzero SDF coefficients');
    colorbar;
    grid on;
end


function write_selection(raw, pc, titleText, basePath)
    figureHandle = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1100, 450]);
    cleanup = onCleanup(@() close(figureHandle)); %#ok<NASGU>
    subplot(1, 2, 1);
    semilogx(raw.model.l2.kappa_grid, ...
        raw.model.l2.objective_in_sample, '--', 'LineWidth', 1.5);
    hold on;
    semilogx(raw.model.l2.kappa_grid, ...
        raw.model.l2.objective_out_of_sample, '-', 'LineWidth', 1.5);
    l2Se = std(raw.model.l2.cv_folds, 1, 2) ...
        / sqrt(size(raw.model.l2.cv_folds, 2));
    semilogx(raw.model.l2.kappa_grid, ...
        raw.model.l2.objective_out_of_sample + l2Se, ':', ...
        'LineWidth', 1);
    semilogx(raw.model.l2.kappa_grid, ...
        raw.model.l2.objective_out_of_sample - l2Se, ':', ...
        'LineWidth', 1);
    legends = {'In sample', 'OOS CV', 'OOS CV +1 s.e.', ...
        'OOS CV -1 s.e.'};
    if isfield(raw.model, 'level_shrinkage')
        level = raw.model.level_shrinkage;
        semilogx(level.prior_root_sr2, ...
            level.objective_out_of_sample, '-.', 'LineWidth', 1.5);
        legends{end + 1} = 'P&S level shrinkage'; %#ok<AGROW>
    end
    % Same vertical range as the author's plot_L2cv.
    ylim([0, max(0.1, min(10, 2 * max(raw.model.l2.objective_out_of_sample)))]);
    xlabel('Root expected SR^2 (kappa)');
    ylabel('Cross-sectional R^2');
    title(['L2 selection: ' titleText]);
    legend(legends, 'Location', 'best');
    grid on;
    subplot(1, 2, 2);
    [rawBest, rawIndex] = max(raw.model.l1l2.cv_objective, [], 1);
    rawLinear = sub2ind(size(raw.model.l1l2.cv_objective), rawIndex, ...
        1:numel(rawIndex));
    rawSe = raw.model.l1l2.cv_standard_error(rawLinear);
    [pcBest, pcIndex] = max(pc.model.l1l2.cv_objective, [], 1);
    pcLinear = sub2ind(size(pc.model.l1l2.cv_objective), pcIndex, ...
        1:numel(pcIndex));
    pcSe = pc.model.l1l2.cv_standard_error(pcLinear);
    semilogx(raw.model.l1l2.nonzero_grid, rawBest, ...
        '-', 'LineWidth', 1.5);
    hold on;
    semilogx(pc.model.l1l2.nonzero_grid, pcBest, ...
        '--', 'LineWidth', 1.5);
    semilogx(raw.model.l1l2.nonzero_grid, rawBest - rawSe, ...
        ':', 'LineWidth', 1);
    semilogx(pc.model.l1l2.nonzero_grid, pcBest - pcSe, ...
        ':', 'LineWidth', 1);
    xlabel('Nonzero SDF coefficients');
    ylabel('Maximum OOS cross-sectional R^2');
    title('Sparsity');
    legend({'Raw', 'PC', 'Raw -1 s.e.', 'PC -1 s.e.'}, ...
        'Location', 'best');
    grid on;
    save_figure(figureHandle, basePath);
end


function write_interaction_contours(cases, basePath)
    ids = {'anomaly1375_raw', 'wfr3400_raw', ...
        'anomaly1375_pc', 'wfr3400_pc'};
    titles = {'50 anomalies', 'WFR', 'PCs: 50 anomalies', 'PCs: WFR'};
    figureHandle = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1100, 850]);
    cleanup = onCleanup(@() close(figureHandle)); %#ok<NASGU>
    for i = 1:4
        subplot(2, 2, i);
        plot_contour(cases.(ids{i}));
        title(titles{i});
    end
    save_figure(figureHandle, basePath);
end


function write_interaction_sparsity(cases, basePath)
    pairs = {{'anomaly1375_raw', 'anomaly1375_pc'}, ...
        {'wfr3400_raw', 'wfr3400_pc'}};
    titles = {'50 anomalies', 'WFR portfolios'};
    figureHandle = figure('Visible', 'off', 'Color', 'w', ...
        'Position', [100, 100, 1100, 450]);
    cleanup = onCleanup(@() close(figureHandle)); %#ok<NASGU>
    for i = 1:2
        subplot(1, 2, i);
        raw = cases.(pairs{i}{1}).model.l1l2;
        pc = cases.(pairs{i}{2}).model.l1l2;
        [rawBest, rawIndex] = max(raw.cv_objective, [], 1);
        rawLinear = sub2ind(size(raw.cv_objective), rawIndex, ...
            1:numel(rawIndex));
        rawSe = raw.cv_standard_error(rawLinear);
        [pcBest, pcIndex] = max(pc.cv_objective, [], 1);
        pcLinear = sub2ind(size(pc.cv_objective), pcIndex, ...
            1:numel(pcIndex));
        pcSe = pc.cv_standard_error(pcLinear);
        semilogx(raw.nonzero_grid, rawBest, ...
            '-', 'LineWidth', 1.5);
        hold on;
        semilogx(pc.nonzero_grid, pcBest, ...
            '--', 'LineWidth', 1.5);
        semilogx(raw.nonzero_grid, rawBest - rawSe, ...
            ':', 'LineWidth', 1);
        semilogx(pc.nonzero_grid, pcBest - pcSe, ...
            ':', 'LineWidth', 1);
        xlabel('Nonzero SDF coefficients');
        ylabel('Maximum OOS cross-sectional R^2');
        title(titles{i});
        legend({'Raw', 'PC', 'Raw -1 s.e.', 'PC -1 s.e.'}, ...
            'Location', 'best');
        grid on;
    end
    save_figure(figureHandle, basePath);
end


function write_coefficient_table(left, right, path)
    leftTable = top_coefficients(left, 'a');
    rightTable = top_coefficients(right, 'b');
    rows = (1:11)';
    output = table(rows, leftTable.label, leftTable.coefficient, ...
        leftTable.absolute_t, rightTable.label, rightTable.coefficient, ...
        rightTable.absolute_t, 'VariableNames', {'rank', 'panel_a_factor', ...
        'panel_a_b', 'panel_a_abs_t', 'panel_b_factor', 'panel_b_b', ...
        'panel_b_abs_t'});
    writetable(output, path);
end


function output = top_coefficients(caseResult, panel)
    model = caseResult.model.l2;
    coefficients = model.optimal.coefficients;
    standardErrors = model.optimal.standard_errors;
    absoluteT = abs(coefficients ./ standardErrors);
    [~, order] = sort(absoluteT, 'descend');
    order = order(1:min(11, numel(order)));
    assert(numel(order) == 11, 'SCS:TooFewTableRows', ...
        'Panel %s has fewer than 11 factors.', panel);
    labels = reshape(string(model.factor_labels(order)), [], 1);
    output = table(labels, coefficients(order), absoluteT(order), ...
        'VariableNames', {'label', 'coefficient', 'absolute_t'});
end


function save_figure(handle, basePath)
    try
        exportgraphics(handle, [basePath '.pdf'], 'ContentType', 'vector');
        exportgraphics(handle, [basePath '.png'], 'Resolution', 200);
    catch
        print(handle, [basePath '.pdf'], '-dpdf', '-bestfit');
        print(handle, [basePath '.png'], '-dpng', '-r200');
    end
end
