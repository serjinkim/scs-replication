function [expanded, names, diagnostics] = ...
        scs_expand_nonlinear(baseCharacteristics, baseIds, baseAvailability)
% Add pairwise interactions, squares and cubes of the base weights (no
% reranking). Base columns must already be zero-net and unit-gross. New
% columns are demeaned over the stocks available for their inputs and scaled
% to unit gross, eq. (33). An all-zero base column gives invalid zero columns.

    assert(isnumeric(baseCharacteristics) && ismatrix(baseCharacteristics) ...
        && isreal(baseCharacteristics), ...
        'base characteristics must be a real numeric matrix');
    assert(all(isfinite(baseCharacteristics(:))), ...
        'base characteristics must be finite (set missing to zero first)');
    assert(iscell(baseIds) && isvector(baseIds), ...
        'baseIds must be a cell vector');

    baseIds = baseIds(:)';
    [stockCount, baseCount] = size(baseCharacteristics);
    if nargin < 3 || isempty(baseAvailability)
        baseAvailability = true(stockCount, baseCount);
    end
    assert(islogical(baseAvailability) ...
        && isequal(size(baseAvailability), size(baseCharacteristics)), ...
        'availability must be a logical mask, same size as the base matrix');
    assert(all(baseCharacteristics(~baseAvailability) == 0), ...
        'nonzero weight on an unavailable stock');
    assert(numel(baseIds) == baseCount, ...
        'number of ids does not match number of base columns');
    validIds = cellfun(@(value) ischar(value) ...
        && ~isempty(regexp(value, '^[A-Za-z0-9_]+$', 'once')), baseIds);
    assert(all(validIds), ...
        'ids can only contain letters, digits and underscores');
    assert(numel(unique(baseIds)) == baseCount, ...
        'duplicate base ids');
    assert(stockCount >= 1, 'no stocks in the cross-section');

    tolerance = 1000 * eps(max(1, stockCount));
    baseValid = false(1, baseCount);
    for column = 1:baseCount
        net = sum(baseCharacteristics(:, column));
        gross = sum(abs(baseCharacteristics(:, column)));
        if gross <= tolerance
            assert(all(baseCharacteristics(:, column) == 0), ...
                'base column with near-zero gross is not exactly zero');
        else
            assert(abs(net) <= tolerance, ...
                'base column %s does not sum to zero', baseIds{column});
            assert(abs(gross - 1) <= tolerance, ...
                'base column %s does not have unit gross', ...
                baseIds{column});
            baseValid(column) = true;
        end
    end

    interactionCount = baseCount * (baseCount - 1) / 2;
    expandedCount = baseCount + interactionCount + baseCount + baseCount;
    expanded = zeros(stockCount, expandedCount);
    names = cell(1, expandedCount);
    valid = false(1, expandedCount);

    cursor = 1;
    expanded(:, cursor:(cursor + baseCount - 1)) = baseCharacteristics;
    for i = 1:baseCount
        names{cursor + i - 1} = ['r_' baseIds{i}];
    end
    valid(cursor:(cursor + baseCount - 1)) = baseValid;
    cursor = cursor + baseCount;

    for left = 1:(baseCount - 1)
        for right = (left + 1):baseCount
            available = baseAvailability(:, left) ...
                & baseAvailability(:, right);
            [expanded(:, cursor), valid(cursor)] = normalize_derived( ...
                baseCharacteristics(:, left) .* baseCharacteristics(:, right), ...
                available);
            names{cursor} = ['rX_' baseIds{left} '__' baseIds{right}];
            cursor = cursor + 1;
        end
    end

    for column = 1:baseCount
        [expanded(:, cursor), valid(cursor)] = normalize_derived( ...
            baseCharacteristics(:, column) .^ 2, ...
            baseAvailability(:, column));
        names{cursor} = ['r2_' baseIds{column}];
        cursor = cursor + 1;
    end

    for column = 1:baseCount
        [expanded(:, cursor), valid(cursor)] = normalize_derived( ...
            baseCharacteristics(:, column) .^ 3, ...
            baseAvailability(:, column));
        names{cursor} = ['r3_' baseIds{column}];
        cursor = cursor + 1;
    end
    assert(cursor == expandedCount + 1, ...
        'wrong number of nonlinear columns');

    diagnostics = struct();
    diagnostics.stock_count = stockCount;
    diagnostics.base_count = baseCount;
    diagnostics.interaction_count = interactionCount;
    diagnostics.square_count = baseCount;
    diagnostics.cube_count = baseCount;
    diagnostics.expanded_count = expandedCount;
    diagnostics.valid_columns = valid;
    diagnostics.invalid_column_count = sum(~valid);

    for column = find(valid)
        assert(abs(sum(expanded(:, column))) <= tolerance, ...
            'derived column %s does not sum to zero', names{column});
        assert(abs(sum(abs(expanded(:, column))) - 1) <= tolerance, ...
            'derived column %s does not have unit gross', ...
            names{column});
    end
end


function [normalized, valid] = normalize_derived(raw, available)
    normalized = zeros(size(raw));
    if sum(available) < 2
        valid = false;
        return
    end
    values = raw(available);
    % subtract values(1) first so a constant column comes out exactly zero
    shifted = values - values(1);
    centered = shifted - mean(shifted);
    gross = sum(abs(centered));
    if ~(isfinite(gross) && gross > 0)
        valid = false;
        return
    end
    normalized(available) = centered / gross;
    valid = true;
end
