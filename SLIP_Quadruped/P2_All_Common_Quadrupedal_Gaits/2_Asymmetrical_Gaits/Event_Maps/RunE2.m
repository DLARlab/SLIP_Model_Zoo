function RunE2(job)
%RUNE2 Write the BG2 fore-daughter event results.
%   RunE2('start') writes the stored crossings to J_ll/E2_start_sets.csv.
%   RunE2(JOB) carries the crossing through any configured waypoints and
%   brackets the event toward lower J when JOB is a name in CFG.e2Paths
%   ('ll1', 'll0p90', 'll0p98', 'll0p80', 'll0p70', or 'll0p60').
%   It writes J_ll/E2_path_<name>.mat, .csv, and _ends.csv.
%   RunE2('points') writes the outcomes at the configured points to
%   J_ll/E2_points.mat and .csv, including failed evaluations.
%   RunE2('curve_up') and RunE2('curve_down') trace the event from the
%   first configured seed path (ll1) and write J_ll/E2_curve_<up|down>.mat,
%   .csv, and _ends.csv. For each further seed s in CFG.e2CurveSeeds,
%   RunE2('curve_up_<s>') and RunE2('curve_down_<s>') trace from s and
%   write J_ll/E2_curve_<up|down>_<s> files, for example with s = 'll0p90'.
%   Each _ends.csv records both bracket ends and their daughter speed
%   extremes at each accepted point.
%   RunE2('plot') exports J_ll/Event_map.png and .pdf.
%
%   See also EventMapSettings, E2StartState, E2Carry, E2Evaluate, CheckE2,
%   PlotEventMap.

    cfg = EventMapSettings();
    job = string(job);
    paths = string({cfg.e2Paths.name});
    suffixes = ["", "_" + string(cfg.e2CurveSeeds(2:end))];
    curveNames = ["up" + suffixes; "down" + suffixes];
    directions = [1 -1];
    curveJobs = "curve_" + curveNames;
    jobs = ["start", paths, "points", curveJobs(:).', "plot"];
    if ~isscalar(job) || ~any(job == jobs)
        error('RunE2:UnknownJob', 'Valid jobs are %s.', strjoin(jobs, ', '));
    end
    if ~isfolder(cfg.outFolder)
        [ok, message] = mkdir(cfg.outFolder);
        if ~ok
            error('RunE2:OutputFolder', '%s', message);
        end
    end

    switch job
        case "start"
            WriteStartSets(cfg);
        case "points"
            WritePoints(cfg);
        case "plot"
            PlotEventMap(cfg);
        otherwise
            [directionIndex, seedIndex] = find(job == curveJobs, 1);
            if isempty(seedIndex)
                RunPath(cfg, cfg.e2Paths(job == paths));
            else
                RunCurve(cfg, char(curveNames(directionIndex, seedIndex)), ...
                    directions(directionIndex), cfg.e2CurveSeeds{seedIndex});
            end
    end
end

function WriteStartSets(cfg)
    names = {'set', 'J', 'll', 'speed', 'energy', 'period', ...
        'multiplier_lo', 'multiplier_hi', 'columns'};
    types = [{'string'}, repmat({'double'}, 1, 7), {'string'}];
    sets = table('Size', [numel(cfg.sets), numel(names)], ...
        'VariableTypes', types, 'VariableNames', names);
    for i = 1:numel(cfg.sets)
        name = cfg.sets(i).name;
        [state, info] = E2StartState(name);
        columns = string(sprintf('%d-%d', info.columns));
        sets(i,:) = {string(name), state.Para(3), state.Para(4), ...
            info.speed, info.energy, info.period, info.multiplier(1), info.multiplier(2), columns};
    end
    writetable(sets, fullfile(cfg.outFolder, 'E2_start_sets.csv'));
end

function RunPath(cfg, spec)
    state0 = E2StartState(spec.startSet);
    [state0, status, message] = CarryRoute(state0, [spec.via, spec.start]);
    if ~strcmp(status, 'ok')
        error('RunE2:Carry', 'Crossing carry for %s failed. %s', spec.name, message);
    end
    Para0 = state0.Para;
    direction = [0; 0; 1; 0; 0; 0; 0];
    path = @(s) Para0 - s*direction;
    stem = fullfile(cfg.outFolder, ['E2_path_' spec.name]);
    opts = cfg.e2Bracket;
    opts.ProgressFile = [stem '.csv'];
    names = {'outcome', 'crossingSpeed', 'endSpeed', 'endMeasure', ...
        'minSpeed', 'maxSpeed', 'columns', 'flag'};
    types = [{'string'}, repmat({'double'}, 1, 6), {'string', 'string'}];
    details = table('Size', [0 numel(names)+1], 'VariableTypes', types, ...
        'VariableNames', [names, {'message'}]);

    result = BracketEvent_Quadruped_v2(@Evaluate, state0, path, spec.sEnd, opts);
    save([stem '.mat'], 'result');
    writetable(result.table, opts.ProgressFile);
    ends = [result.table(:, {'s', 'J', 'll', 'g', 'status'}), details(:, names), ...
        result.table(:, {'seconds'}), details(:, {'message'})];
    writetable(ends, [stem '_ends.csv']);

    function [g, state, info] = Evaluate(state, Para)
        [g, state, info] = E2Evaluate(state, Para);
        details(end+1,:) = {string(info.outcome), info.crossingSpeed, info.endSpeed, ...
            info.endMeasure, info.minSpeed, info.maxSpeed, info.columns, ...
            string(info.flag), string(info.message)};
    end
end

function WritePoints(cfg)
    names = {'name', 'J', 'll', 'g', 'status', 'outcome', 'crossingSpeed', ...
        'endSpeed', 'minSpeed', 'maxSpeed', 'columns', 'flag', 'seconds', 'message'};
    types = [{'string'}, repmat({'double'}, 1, 3), {'string', 'string'}, ...
        repmat({'double'}, 1, 5), {'string', 'double', 'string'}];
    points = table('Size', [numel(cfg.e2Points), numel(names)], ...
        'VariableTypes', types, 'VariableNames', names);
    for i = 1:numel(cfg.e2Points)
        spec = cfg.e2Points(i);
        state = E2StartState(spec.startSet);
        started = tic;
        [state, status, message] = CarryRoute(state, spec.via);
        g = NaN;
        info = struct('status', status, 'message', message, 'outcome', '', ...
            'crossingSpeed', NaN, 'endSpeed', NaN, 'minSpeed', NaN, ...
            'maxSpeed', NaN, 'columns', 0, 'flag', '');
        if strcmp(status, 'ok')
            Para = state.Para;
            Para(3:4) = spec.point;
            try
                [g, ~, info] = E2Evaluate(state, Para);
            catch ME
                info.status = 'evaluation-failed';
                info.message = ME.message;
            end
        end
        points(i,:) = {string(spec.name), spec.point(1), spec.point(2), g, ...
            string(info.status), string(info.outcome), info.crossingSpeed, info.endSpeed, ...
            info.minSpeed, info.maxSpeed, info.columns, string(info.flag), ...
            toc(started), string(info.message)};
    end
    stem = fullfile(cfg.outFolder, 'E2_points');
    save([stem '.mat'], 'points');
    writetable(points, [stem '.csv']);
end

function [state, status, message] = CarryRoute(state, route)
    status = 'ok';
    message = '';
    nLegs = size(route, 2);
    for leg = 1:nLegs
        origin = state.Para(3:4);
        target = route(:, leg);
        try
            [state, carry] = E2Carry(state, target);
            status = carry.status;
            detail = carry.message;
        catch ME
            status = 'carry-failed';
            detail = ME.message;
        end
        if ~strcmp(status, 'ok')
            message = sprintf('Leg %d/%d from (J %.9g, ll %.9g) to (J %.9g, ll %.9g). %s', ...
                leg, nLegs, origin(1), origin(2), target(1), target(2), detail);
            return;
        end
    end
end

function RunCurve(cfg, name, direction, seedName)
    filename = fullfile(cfg.outFolder, ['E2_path_' seedName '.mat']);
    if ~isfile(filename)
        error('RunE2:MissingSeed', 'Missing %s. Run RunE2(''%s'') first.', ...
            filename, seedName);
    end
    data = load(filename, 'result');
    result = data.result;
    lo = result.lo;
    hi = result.hi;
    if isempty(lo) || isempty(hi) || sign(lo.g)*sign(hi.g) ~= -1
        error('RunE2:SeedSigns', 'Seed path %s needs two bracket ends with opposite nonzero signs.', ...
            seedName);
    end
    seed.Para = result.ParaEvent;
    seed.lo = struct('Para', lo.state.Para, 'g', lo.g, 'state', lo.state, 'info', lo.info);
    seed.hi = struct('Para', hi.state.Para, 'g', hi.g, 'state', hi.state, 'info', hi.info);
    seed.plane = [3 4];

    stem = fullfile(cfg.outFolder, ['E2_curve_' name]);
    opts = cfg.e2Curve;
    opts.Direction = direction;
    opts.ProgressFile = [stem '.csv'];
    curve = TraceEventCurve_Quadruped_v2(@E2Evaluate, seed, opts);
    save([stem '.mat'], 'curve');
    writetable(curve.points, opts.ProgressFile);
    ends = [curve.points(:, {'J', 'll'}), ...
        CurveEndRows(curve.ends, 'lo'), CurveEndRows(curve.ends, 'hi')];
    writetable(ends, [stem '_ends.csv']);
end

function rows = CurveEndRows(ends, side)
    names = {'J', 'll', 'g', 'outcome', 'endSpeed', 'crossingSpeed', ...
        'minSpeed', 'maxSpeed', 'columns', 'flag'};
    types = {'double', 'double', 'double', 'string', 'double', 'double', ...
        'double', 'double', 'double', 'string'};
    rows = table('Size', [numel(ends) numel(names)], 'VariableTypes', types, ...
        'VariableNames', strcat(names, ['_' side]));
    for i = 1:numel(ends)
        item = ends(i).(side);
        info = item.info;
        rows(i,:) = {item.Para(3), item.Para(4), item.g, string(info.outcome), ...
            info.endSpeed, info.crossingSpeed, InfoField(info, 'minSpeed', NaN), ...
            InfoField(info, 'maxSpeed', NaN), InfoField(info, 'columns', NaN), ...
            string(InfoField(info, 'flag', ""))};
    end
end

function value = InfoField(info, name, default)
    value = default;
    if isfield(info, name)
        value = info.(name);
    end
end
