function left = scs_asof_join(left, right, leftDate, rightDate, ...
        variables, prefix, enforceSourceEnd)
%SCS_ASOF_JOIN Attach the latest available PERMNO observation by date.

    if nargin < 7
        enforceSourceEnd = false;
    end

    variables = cellstr(string(variables));
    scs_require_columns(left, {'permno', leftDate}, 'left as-of table');
    scs_require_columns(right, [{'permno', rightDate}, variables], ...
        'right as-of table');
    left = sortrows(left, {'permno', leftDate});
    right = sortrows(right, {'permno', rightDate});
    leftDates = left.(leftDate);
    rightDates = right.(rightDate);
    assert(~any(ismissing(leftDates)) && ~any(ismissing(rightDates)), ...
        'SCS:MissingAsOfDate', ...
        'As-of join keys must have nonmissing dates.');
    rightGroups = findgroups(right.permno, rightDates);
    rightCounts = splitapply(@numel, right.permno, rightGroups);
    assert(all(rightCounts == 1), 'SCS:DuplicateAsOfSource', ...
        'As-of source contains duplicate PERMNO-date keys.');
    availableDates = rightDates(~ismissing(rightDates));
    assert(~isempty(availableDates), 'SCS:EmptyAsOfSource', ...
        'The right-hand as-of source has no valid dates.');
    sourceEnd = max(availableDates);
    matchedRight = zeros(height(left), 1);
    leftFirst = find([true; left.permno(2:end) ~= left.permno(1:end-1)]);
    leftLast = [leftFirst(2:end) - 1; height(left)];
    rightFirst = find([true; right.permno(2:end) ~= right.permno(1:end-1)]);
    rightLast = [rightFirst(2:end) - 1; height(right)];
    leftPermnos = left.permno(leftFirst);
    rightPermnos = right.permno(rightFirst);
    [hasRight, rightGroup] = ismember(leftPermnos, rightPermnos);
    for company = 1:numel(leftFirst)
        if ~hasRight(company)
            continue
        end
        leftRows = leftFirst(company):leftLast(company);
        groupIndex = rightGroup(company);
        rightRows = rightFirst(groupIndex):rightLast(groupIndex);
        rightCursor = 0;
        for row = leftRows
            if enforceSourceEnd && leftDates(row) > sourceEnd
                continue
            end
            while rightCursor < numel(rightRows) && ...
                    rightDates(rightRows(rightCursor + 1)) <= leftDates(row)
                rightCursor = rightCursor + 1;
            end
            if rightCursor == 0
                continue
            end
            sourceRow = rightRows(rightCursor);
            matchedRight(row) = sourceRow;
        end
    end
    matched = matchedRight > 0;
    for i = 1:numel(variables)
        source = right.(variables{i});
        outputName = [prefix variables{i}];
        if isnumeric(source)
            target = nan(height(left), 1);
        elseif isdatetime(source)
            target = NaT(height(left), 1);
        else
            target = strings(height(left), 1);
        end
        target(matched) = source(matchedRight(matched));
        left.(outputName) = target;
    end
end
