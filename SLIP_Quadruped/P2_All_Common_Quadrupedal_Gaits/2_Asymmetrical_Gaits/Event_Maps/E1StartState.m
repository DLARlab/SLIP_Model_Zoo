function [state, info] = E1StartState(setName)
%E1STARTSTATE Solve a stored BG2 orbit at the fixed speed for event E1.
%   [STATE, INFO] = E1StartState(SETNAME) finds the BIP to BG2 tree edge
%   for SETNAME, then locates and solves for a BG2 orbit at the target
%   mean speed. STATE holds the parameters, orbit and speed target. INFO
%   gives the contact margin, its limiting leg and phase, energy, period,
%   mean speed, solve residual, BG2 filename and bracket columns, and
%   the corresponding data from the stored junction.
%
%   See also E1JunctionState, E1Evaluate, TrackFixedSpeed_Quadruped_v2.

    cfg = EventMapSettings();
    setName = string(setName);
    if ~isscalar(setName) || ~any(strcmp(setName, {cfg.sets.name}))
        error('E1StartState:UnknownSet', 'Expected a parameter set from EventMapSettings.');
    end
    setFolder = fullfile(cfg.dataRoot, setName);
    edgeFile = fullfile(setFolder, 'bifurcation_tree_edges.csv');
    importOptions = detectImportOptions(edgeFile);
    importOptions = setvartype(importOptions, {'parent', 'daughter', 'daughter_columns'}, 'string');
    edges = readtable(edgeFile, importOptions);
    match = startsWith(edges.parent, 'C0/C0_BIP') & startsWith(edges.daughter, 'C2/C2_BG2');
    if nnz(match) ~= 1
        error('E1StartState:EdgeCount', 'Expected one BIP to BG2 edge in %s, found %d.', ...
            edgeFile, nnz(match));
    end
    bg2 = edges.daughter(match);
    junctionColumn = str2double(edges.daughter_columns(match));
    branch = load(fullfile(setFolder, bg2), 'results');
    if ~isfinite(junctionColumn) || junctionColumn ~= fix(junctionColumn) || ...
            junctionColumn < 1 || junctionColumn > size(branch.results, 2)
        error('E1StartState:DaughterColumn', 'Invalid BG2 junction column in %s.', edgeFile);
    end
    [columns, nearest] = SpeedBracket(branch.results, junctionColumn, cfg.e1Speed);
    if isempty(columns)
        error('E1StartState:SpeedBracket', 'BG2 in %s has no bracket at mean speed %.9g.', ...
            setFolder, cfg.e1Speed);
    end

    seed = branch.results(:, nearest);
    state = struct('Para', seed(23:29), 'Z', seed(1:22), 'speed', cfg.e1Speed);
    [state, track] = TrackFixedSpeed_Quadruped_v2(state, state.Para, cfg.speedTrack);
    if ~strcmp(track.status, 'ok') || ~(track.residual <= cfg.speedTrack.CarryTolerance)
        error('E1StartState:FixedSpeedSolve', 'Fixed-speed solve failed for %s (residual %.3g). %s', ...
            setName, track.residual, track.message);
    end
    m = ContactMargins_Quadruped_v2(state.Z, state.Para);
    if ~m.valid || ~isfinite(m.energy) || ~isfinite(m.meanSpeed)
        error('E1StartState:ContactMargins', 'Invalid contact margins for fixed-speed BG2 in %s.', setFolder);
    end
    [~, junction] = E1JunctionState(setName);
    info = struct('g', m.pull, 'leg', m.pullLeg, 'phase', m.phase, ...
        'energy', m.energy, 'period', state.Z(22), 'meanSpeed', m.meanSpeed, ...
        'residual', track.residual, 'bg2', bg2, 'columns', columns, 'junction', junction);
end

function [columns, nearest] = SpeedBracket(results, junctionColumn, speed)
    n = size(results, 2);
    junction = ContactAdmissibility(results(:, junctionColumn));
    direction = [1, -1];
    previousSpeed = [junction.meanSpeed, junction.meanSpeed];
    columns = [];
    nearest = [];
    % For an interior junction, visit both sides in order of distance.
    for distance = 1:max(n - junctionColumn, junctionColumn - 1)
        for side = 1:numel(direction)
            current = junctionColumn + distance * direction(side);
            if current < 1 || current > n, continue; end
            adm = ContactAdmissibility(results(:, current));
            speeds = [previousSpeed(side), adm.meanSpeed];
            if all(isfinite(speeds)) && min(speeds) <= speed && speed <= max(speeds)
                pair = [current - direction(side), current];
                [~, endpoint] = min(abs(speeds - speed));
                columns = sort(pair);
                nearest = pair(endpoint);
                return;
            end
            previousSpeed(side) = adm.meanSpeed;
        end
    end
end
