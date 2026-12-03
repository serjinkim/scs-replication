function [expanded, names, diagnostics] = ...
        scs_expand_nonlinear(baseCharacteristics, baseIds, baseAvailability)
%SCS_EXPAND_NONLINEAR Add interactions, squares, and cubes without reranking.
%
% Each nonzero input column must already have zero net and unit gross
% exposure. Derived columns are centered over the joint available-stock
% cross-section and unit-gross normalized according to paper equation (33).
% Zero base columns propagate as invalid zero columns.

    assert(isnumeric(baseCharacteristics) && ismatrix(baseCharacteristics) ...
        && isreal(baseCharacteristics), 'SCS:InvalidBaseCharacteristics', ...
        'Base characteristics must be a real numeric matrix.');
    assert(all(isfinite(baseCharacteristics(:))), ...
        'SCS:NonFiniteBaseCharacteristics', ...
        'Base characteristics must be finite; replace remaining missing values with zero first.');
    assert(iscell(baseIds) && isvector(baseIds), ...
        'SCS:InvalidCharacteristicNames', ...
        'Base characteristic identifiers must be a cell vector.');

    baseIds = baseIds(:)';
    [stockCount, baseCount] = size(baseCharacteristics);
    if nargin < 3 || isempty(baseAvailability)
        baseAvailability = true(stockCount, baseCount);
    end
    assert(islogical(baseAvailability) ...
        && isequal(size(baseAvailability), size(baseCharacteristics)), ...
        'SCS:InvalidCharacteristicAvailability', ...
        'Availability must be a logical mask matching the base matrix.');
    assert(all(baseCharacteristics(~baseAvailability) == 0), ...
        'SCS:UnavailableCharacteristicExposure', ...
        'An unavailable stock-characteristic row has nonzero exposure.');
    assert(numel(baseIds) == baseCount, 'SCS:CharacteristicNameCountMismatch', ...
        'The number of identifiers must equal the number of base columns.');
    validIds = cellfun(@(value) ischar(value) ...
        && ~isempty(regexp(value, '^[A-Za-z0-9_]+$', 'once')), baseIds);
    assert(all(validIds), 'SCS:InvalidCharacteristicName', ...
        'Identifiers may contain only letters, numbers, and underscores.');
    assert(numel(unique(baseIds)) == baseCount, ...
        'SCS:DuplicateCharacteristicName', ...
        'Base characteristic identifiers must be unique.');
    assert(stockCount >= 1, 'SCS:EmptyCharacteristicCrossSection', ...
        'At least one stock row is required.');

    tolerance = 1000 * eps(max(1, stockCount));
    baseValid = false(1, baseCount);
    for column = 1:baseCount
        net = sum(baseCharacteristics(:, column));
        gross = sum(abs(baseCharacteristics(:, column)));
        if gross <= tolerance
            assert(all(baseCharacteristics(:, column) == 0), ...
                'SCS:InvalidZeroBaseCharacteristic', ...
                'A near-zero-gross base column must be exactly zero.');
        else
            assert(abs(net) <= tolerance, 'SCS:NonZeroBaseCharacteristic', ...
                'Base characteristic %s does not sum to zero.', baseIds{column});
            assert(abs(gross - 1) <= tolerance, ...
                'SCS:NonUnitGrossBaseCharacteristic', ...
                'Base characteristic %s does not have unit gross exposure.', ...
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
    assert(cursor == expandedCount + 1, 'SCS:NonlinearCountMismatch', ...
        'Nonlinear characteristic construction produced the wrong count.');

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
            'SCS:NonZeroDerivedCharacteristic', ...
            'Derived characteristic %s does not sum to zero.', names{column});
        assert(abs(sum(abs(expanded(:, column))) - 1) <= tolerance, ...
            'SCS:NonUnitGrossDerivedCharacteristic', ...
            'Derived characteristic %s does not have unit gross exposure.', ...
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
    % Remove the common level first so an exactly constant column stays zero.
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
