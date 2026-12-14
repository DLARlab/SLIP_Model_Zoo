function [state, info] = E2StartState(setName)
%E2STARTSTATE Load the stored BG2 fore-leg crossing for event E2.
%   [STATE, INFO] = E2StartState(SETNAME) finds the unique BG2 to FG2_H
%   edge for SETNAME and its stored +1 critical orbit. STATE holds the
%   parameters, parent bracket, critical orbit and crossing identity, plus
%   the parent branch and bifurcation record needed to switch branches.
%   INFO gives the crossing speed, energy, period, bracket multipliers,
%   relative parent and daughter filenames, and parent bracket columns.
%
%   See also EventMapSettings, E2Carry, TrackCrossing_Quadruped_v2.

    cfg = EventMapSettings();
    setName = string(setName);
    if ~isscalar(setName) || ~any(strcmp(setName, {cfg.sets.name}))
        error('E2StartState:UnknownSet', 'Expected a parameter set from EventMapSettings.');
    end
    setFolder = fullfile(cfg.dataRoot, setName);
    edgeFile = fullfile(setFolder, 'bifurcation_tree_edges.csv');
    importOptions = detectImportOptions(edgeFile);
    importOptions = setvartype(importOptions, {'parent', 'parent_columns', 'daughter'}, 'string');
    edges = readtable(edgeFile, importOptions);
    match = edges.parent == ("C2/C2_BG2_" + setName + ".mat") & ...
        startsWith(edges.daughter, 'C2/C2_FG2_H');
    if nnz(match) ~= 1
        error('E2StartState:EdgeCount', 'Expected one BG2 to FG2_H edge in %s, found %d.', ...
            edgeFile, nnz(match));
    end

    parent = edges.parent(match);
    daughter = edges.daughter(match);
    columns = str2double(split(edges.parent_columns(match), '-')).';
    parentFile = fullfile(setFolder, parent);
    branch = load(parentFile, 'results');
    if numel(columns) ~= 2 || any(~isfinite(columns) | columns ~= fix(columns)) || ...
            diff(columns) ~= 1 || columns(1) < 1 || columns(2) > size(branch.results, 2)
        error('E2StartState:ParentColumns', 'Invalid parent bracket in %s.', edgeFile);
    end
    pair = branch.results(:, columns);

    [parentFolder, parentLeaf, ext] = fileparts(char(parentFile));
    files = BranchFloquetFiles(parentFolder, [parentLeaf ext]);
    saved = load(files.critical, 'critical');
    match = arrayfun(@(entry) strcmp(entry.type, '+1') && ...
        isequal(entry.columns(:).', columns), saved.critical);
    if nnz(match) ~= 1
        error('E2StartState:CriticalCount', ...
            'Expected one +1 critical entry for columns %d-%d in %s, found %d.', ...
            columns(1), columns(2), files.critical, nnz(match));
    end
    entry = saved.critical(match);
    record = entry.record;
    if ~isequal(record.columns(:).', columns)
        error('E2StartState:CriticalBracket', 'The crossing record in %s uses a different bracket.', ...
            files.critical);
    end

    Para = entry.Para(:);
    Zc = entry.Zc(:);
    direction = record.direction(:);
    directionNorm = norm(direction);
    multiplier = real(record.multiplier(:).');
    if ~strcmp(record.type, '+1') || numel(multiplier) ~= 2 || ...
            numel(direction) ~= 12 || ~isfinite(directionNorm) || directionNorm == 0
        error('E2StartState:CrossingIdentity', 'Invalid crossing record in %s.', files.critical);
    end
    adm = ContactAdmissibility(pair);
    slope = diff(multiplier) * diff(adm.energy);
    if ~isfinite(slope) || slope == 0
        error('E2StartState:CrossingIdentity', 'Undefined crossing orientation in %s.', files.critical);
    end
    critical = ContactAdmissibility([Zc; Para]);
    if ~critical.valid || ~isfinite(critical.energy)
        error('E2StartState:CrossingIdentity', 'Invalid stored crossing orbit in %s.', files.critical);
    end
    record.columns = columns;
    state = struct('Para', Para, 'pair', pair, 'Zc', Zc, 'direction', direction / directionNorm, ...
        'multiplier', multiplier, 'orientation', sign(slope), 'energy', critical.energy, ...
        'parent', branch.results, 'bifurcation', record);
    info = struct('speed', critical.meanSpeed, 'energy', critical.energy, 'period', Zc(22), ...
        'multiplier', multiplier, 'parent', parent, 'daughter', daughter, 'columns', columns);
end
