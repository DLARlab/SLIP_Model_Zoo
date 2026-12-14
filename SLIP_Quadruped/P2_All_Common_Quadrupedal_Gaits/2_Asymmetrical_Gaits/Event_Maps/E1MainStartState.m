function [state, info] = E1MainStartState(setName)
%E1MAINSTARTSTATE Solve the tree's BG2 orbit at the main E1 anchor speed.
%   [STATE, INFO] = E1MainStartState(SETNAME) finds the BIP to BG2 tree
%   edge, walks along the stored BG2 branch toward rising speed, and
%   uses the first column at or above the target to solve at the exact
%   anchor speed.
%   INFO records the BG2 filename, anchor and junction column numbers,
%   and the energy and push margin of the anchor and stored BG2 junction column.
%
%   See also E1StartState, E1MainEvaluate, ContactMargins_Quadruped_v2.

    cfg = EventMapSettings();
    setName = string(setName);
    if ~isscalar(setName) || ~any(strcmp(setName, {cfg.sets.name}))
        error('E1MainStartState:UnknownSet', 'Expected a parameter set from EventMapSettings.');
    end
    setFolder = fullfile(cfg.dataRoot, setName);
    edgeFile = fullfile(setFolder, 'bifurcation_tree_edges.csv');
    importOptions = detectImportOptions(edgeFile);
    importOptions = setvartype(importOptions, {'parent', 'daughter', 'daughter_columns'}, 'string');
    edges = readtable(edgeFile, importOptions);
    match = startsWith(edges.parent, 'C0/C0_BIP') & startsWith(edges.daughter, 'C2/C2_BG2');
    if nnz(match) ~= 1
        error('E1MainStartState:EdgeCount', 'Expected one BIP to BG2 edge in %s, found %d.', ...
            edgeFile, nnz(match));
    end
    bg2 = edges.daughter(match);
    junctionColumn = str2double(edges.daughter_columns(match));
    branch = load(fullfile(setFolder, bg2), 'results');
    n = size(branch.results, 2);
    if ~isfinite(junctionColumn) || junctionColumn ~= fix(junctionColumn) || ...
            junctionColumn < 1 || junctionColumn > n
        error('E1MainStartState:DaughterColumn', 'Invalid BG2 junction column in %s.', edgeFile);
    end
    adm = ContactAdmissibility(branch.results);
    anchorColumn = FindAnchorColumn(adm.meanSpeed, junctionColumn, cfg.main.AnchorSpeed);
    if isempty(anchorColumn)
        error('E1MainStartState:AnchorSpeed', 'BG2 in %s does not reach mean speed %.9g from its junction.', ...
            setFolder, cfg.main.AnchorSpeed);
    end

    seed = branch.results(:, anchorColumn);
    state = struct('Para', seed(23:29), 'Z', seed(1:22), 'speed', cfg.main.AnchorSpeed);
    [state, track] = TrackFixedSpeed_Quadruped_v2(state, state.Para, cfg.speedTrack);
    if ~strcmp(track.status, 'ok')
        error('E1MainStartState:FixedSpeedSolve', 'Fixed-speed solve failed for %s (residual %.3g). %s', ...
            setName, track.residual, track.message);
    end
    m = ContactMargins_Quadruped_v2(state.Z, state.Para);
    if ~m.valid || ~isfinite(m.energy)
        error('E1MainStartState:ContactMargins', 'Invalid contact margins for the BG2 anchor in %s.', setFolder);
    end
    junction = ContactMargins_Quadruped_v2(branch.results(1:22, junctionColumn), ...
        branch.results(23:29, junctionColumn));
    if ~junction.valid || ~isfinite(adm.energy(junctionColumn))
        error('E1MainStartState:ContactMargins', 'Invalid contact margins for the BG2 junction in %s.', setFolder);
    end
    info = struct('bg2', bg2, 'anchorColumn', anchorColumn, ...
        'junctionColumn', junctionColumn, 'junctionEnergy', adm.energy(junctionColumn), ...
        'junctionG', junction.pull, 'energy', m.energy, 'g', m.pull);
end

function column = FindAnchorColumn(speed, junction, target)
    column = [];
    if speed(junction) >= target
        column = junction;
        return;
    end
    n = numel(speed);
    adjacent = [junction - 1, junction + 1];
    adjacent = adjacent(adjacent >= 1 & adjacent <= n);
    rising = adjacent(speed(adjacent) > speed(junction));
    if isempty(rising), return; end
    [~, k] = max(speed(rising));
    if rising(k) > junction
        steps = junction:n;
    else
        steps = junction:-1:1;
    end
    k = find(speed(steps) >= target, 1, 'first');
    column = steps(k);
end
