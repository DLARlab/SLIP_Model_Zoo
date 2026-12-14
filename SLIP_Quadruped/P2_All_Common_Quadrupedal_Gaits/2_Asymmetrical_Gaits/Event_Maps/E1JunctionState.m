function [state, info] = E1JunctionState(setName)
%E1JUNCTIONSTATE Load the stored BIP to BG2 junction for event E1.
%   [STATE, INFO] = E1JunctionState(SETNAME) finds the unique junction in the
%   edge table for SETNAME and its stored +1 critical orbit. STATE holds
%   the parameters, parent bracket, critical orbit and crossing identity.
%   INFO gives the push margin g, limiting leg and stance phase, energy,
%   period, relative parent filename and bracket columns.
%
%   See also EventMapSettings, TrackCrossing_Quadruped_v2, ContactMargins_Quadruped_v2.

    cfg = EventMapSettings();
    setName = string(setName);
    if ~isscalar(setName) || ~any(strcmp(setName, {cfg.sets.name}))
        error('E1JunctionState:UnknownSet', 'Expected a parameter set from EventMapSettings.');
    end
    setFolder = fullfile(cfg.dataRoot, setName);
    edgeFile = fullfile(setFolder, 'bifurcation_tree_edges.csv');
    importOptions = detectImportOptions(edgeFile);
    importOptions = setvartype(importOptions, {'parent', 'parent_columns', 'daughter'}, 'string');
    edges = readtable(edgeFile, importOptions);
    match = startsWith(edges.parent, 'C0/C0_BIP') & startsWith(edges.daughter, 'C2/C2_BG2');
    if nnz(match) ~= 1
        error('E1JunctionState:EdgeCount', 'Expected one BIP to BG2 edge in %s, found %d.', ...
            edgeFile, nnz(match));
    end

    parent = edges.parent(match);
    columns = str2double(split(edges.parent_columns(match), '-')).';
    parentFile = fullfile(setFolder, parent);
    branch = load(parentFile, 'results');
    if numel(columns) ~= 2 || any(~isfinite(columns) | columns ~= fix(columns)) || ...
            diff(columns) ~= 1 || columns(1) < 1 || columns(2) > size(branch.results, 2)
        error('E1JunctionState:ParentColumns', 'Invalid parent bracket in %s.', edgeFile);
    end
    pair = branch.results(:, columns);

    [parentFolder, parentLeaf, ext] = fileparts(char(parentFile));
    files = BranchFloquetFiles(parentFolder, [parentLeaf ext]);
    saved = load(files.critical, 'critical');
    match = arrayfun(@(entry) strcmp(entry.type, '+1') && ...
        isequal(entry.columns(:).', columns), saved.critical);
    if nnz(match) ~= 1
        error('E1JunctionState:CriticalCount', ...
            'Expected one +1 critical entry for columns %d-%d in %s, found %d.', ...
            columns(1), columns(2), files.critical, nnz(match));
    end
    entry = saved.critical(match);
    record = entry.record;
    if ~isequal(record.columns(:).', columns)
        error('E1JunctionState:CriticalBracket', 'The crossing multipliers in %s use a different bracket.', ...
            files.critical);
    end

    Para = entry.Para(:);
    Zc = entry.Zc(:);
    direction = record.direction(:);
    directionNorm = norm(direction);
    multiplier = real(record.multiplier(:).');
    adm = ContactAdmissibility(pair);
    orientation = sign(diff(multiplier) * diff(adm.energy));
    if ~isfinite(directionNorm) || directionNorm == 0 || ~isfinite(orientation) || orientation == 0
        error('E1JunctionState:CrossingIdentity', 'Undefined crossing direction or orientation in %s.', ...
            files.critical);
    end
    m = ContactMargins_Quadruped_v2(Zc, Para);
    if ~m.valid || ~isfinite(m.energy)
        error('E1JunctionState:ContactMargins', 'Invalid contact margins for the stored junction in %s.', ...
            files.critical);
    end
    state = struct('Para', Para, 'pair', pair, 'Zc', Zc, 'direction', direction / directionNorm, ...
        'multiplier', multiplier, 'orientation', orientation, 'energy', m.energy);
    info = struct('g', m.pull, 'leg', m.pullLeg, 'phase', m.phase, ...
        'energy', m.energy, 'period', Zc(22), 'parent', parent, 'columns', columns);
end
