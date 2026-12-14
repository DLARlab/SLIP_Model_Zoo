function [edges, dropped, repeats] = DropRepeatedJunctions(edges)
%DROPREPEATEDJUNCTIONS Keep the first retained junction with reciprocal links.
%   [EDGES, DROPPED] preserves row order in both outputs. The optional
%   REPEATS has one pair of input row indices per repeated junction, for
%   the first rows of the dropped junction and the one it repeats.

    dropped = edges([], :);
    repeats = zeros(0, 2);
    if isempty(edges)
        return;
    end

    keys = [string(edges.parent), string(edges.parent_columns)];
    [junctions, firstRows, group] = unique(keys, 'rows', 'stable');
    daughters = string(edges.daughter);
    daughterColumns = edges.daughter_columns;
    if ~isnumeric(daughterColumns)
        daughterColumns = str2double(string(daughterColumns));
    end
    certified = string(edges.status) == "certified";
    columnSlack = 1;

    % links(i, j) records a certified link into junction j's bracket.
    junctionCount = size(junctions, 1);
    links = false(junctionCount);
    for j = 1:junctionCount
        bracket = str2double(split(junctions(j, 2), '-'));
        assert(~isempty(bracket) && numel(bracket) <= 2 && all(isfinite(bracket)), ...
            'DropRepeatedJunctions:InvalidBracket', 'Invalid bracket for %s: %s.', ...
            junctions(j, 1), junctions(j, 2));
        matching = certified & daughters == junctions(j, 1) & ...
            daughterColumns >= min(bracket) - columnSlack & ...
            daughterColumns <= max(bracket) + columnSlack;
        links(group(matching), j) = true;
    end

    repeatOf = zeros(junctionCount, 1);
    for j = 2:junctionCount
        earlier = 1:j-1;
        match = find(repeatOf(earlier) == 0 & links(earlier, j) & links(j, earlier).', 1);
        if ~isempty(match)
            repeatOf(j) = earlier(match);
        end
    end
    repeated = repeatOf ~= 0;
    repeats = [firstRows(repeated, 1), firstRows(repeatOf(repeated), 1)];
    remove = repeated(group);
    dropped = edges(remove, :);
    edges = edges(~remove, :);
end
