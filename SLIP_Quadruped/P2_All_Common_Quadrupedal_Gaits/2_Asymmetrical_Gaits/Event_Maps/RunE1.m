function RunE1(job)
%RUNE1 Write the low-speed and descent-to-BIP BG2 event results.
%   RunE1('built') writes the fixed-speed and BIP to BG2 junction margins
%   for the stored sets to J_ll/E1_built_sets.csv.
%   RunE1(JOB) with JOB 'll0p65', 'll0p70', 'll0p80', or 'll1' writes the
%   corresponding J path to J_ll/E1_path_<name>.mat and .csv.
%   RunE1('summary') writes one row per saved path to J_ll/E1_events.csv.
%   In the summary, lo and hi follow increasing path coordinate s, and
%   leg and phase come from the bracket end with the smaller |g|.
%   RunE1('curve_up') and RunE1('curve_down') trace E1 at the configured
%   trace speed from a shared, speed-chained seed. They write
%   J_ll/E1_curve_<up|down>.mat and .csv.
%   RunE1('curve_check') chains independent J paths to the trace speed
%   and compares them with the saved curves in E1_curve_path_events.csv.
%   It chains additional speeds at sampled curve points and fits a
%   power law, writing E1_curve_speed.csv and E1_curve_speed_fit.csv.
%   RunE1(JOB) with JOB 'main_ll0p70', 'main_ll0p80', or 'main_ll1'
%   brackets where the tree's BG2 can descend to BIP with every leg
%   pushing. It carries the anchor through any configured waypoints
%   before bracketing and writes J_ll/E1_main_path_<name>.mat and .csv,
%   and an _ends.csv with descent diagnostics and failure messages.
%   RunE1('main_curve_up') and RunE1('main_curve_down') trace that event
%   from the configured main path. They write J_ll/E1_main_curve_<up|down>
%   files with the curve and an _ends.csv with both ends at each point.
%   RunE1('plot') exports the event map to J_ll/Event_map.png and .pdf.
%
%   See also EventMapSettings, E1StartState, E1Evaluate, CheckE1,
%   E1MainStartState, E1MainEvaluate, FitSpeedPower, PlotEventMap.

    cfg = EventMapSettings();
    job = string(job);
    mainPaths = "main_" + string({cfg.mainPaths.name});
    jobs = ["built", "summary", string({cfg.paths.name}), ...
        "curve_up", "curve_down", "curve_check", mainPaths, ...
        "main_curve_up", "main_curve_down", "plot"];
    if ~isscalar(job) || ~any(job == jobs)
        error('RunE1:UnknownJob', ...
            ['Use built, summary, ll0p65, ll0p70, ll0p80, ll1, curve_up, curve_down, curve_check, ' ...
             'main_ll0p70, main_ll0p80, main_ll1, main_curve_up, main_curve_down, or plot.']);
    end
    if ~isfolder(cfg.outFolder)
        [ok, message] = mkdir(cfg.outFolder);
        if ~ok
            error('RunE1:OutputFolder', '%s', message);
        end
    end

    switch job
        case "built"
            WriteBuiltSets(cfg);
        case "summary"
            WriteSummary(cfg.outFolder);
        case "curve_up"
            RunCurve(cfg, 'up', 1);
        case "curve_down"
            RunCurve(cfg, 'down', -1);
        case "curve_check"
            CheckCurves(cfg);
        case {"main_ll0p70", "main_ll0p80", "main_ll1"}
            RunMainPath(cfg, cfg.mainPaths(job == mainPaths));
        case "main_curve_up"
            RunMainCurve(cfg, 'up', 1);
        case "main_curve_down"
            RunMainCurve(cfg, 'down', -1);
        case "plot"
            PlotEventMap(cfg);
        otherwise
            RunPath(cfg, cfg.paths(job == string({cfg.paths.name})));
    end
end

function WriteBuiltSets(cfg)
    fields = {'set', 'J', 'll', ...
        'g', 'leg', 'phase', 'energy', 'period', 'residual', 'bg2_columns', ...
        'junction_g', 'junction_leg', 'junction_phase', 'junction_energy', ...
        'junction_period', 'parent', 'parent_columns', ...
        'expected_sign', 'agrees', 'junction_agrees'};
    types = {'string', 'double', 'double', ...
        'double', 'double', 'double', 'double', 'double', 'double', 'string', ...
        'double', 'double', 'double', 'double', 'double', 'string', 'string', ...
        'double', 'logical', 'logical'};
    built = table('Size', [numel(cfg.sets), numel(fields)], ...
        'VariableTypes', types, 'VariableNames', fields);
    for i = 1:numel(cfg.sets)
        paramSet = cfg.sets(i);
        [state, info] = E1StartState(paramSet.name);
        junction = info.junction;
        bg2Columns = string(sprintf('%d-%d', info.columns));
        parentColumns = string(sprintf('%d-%d', junction.columns));
        expected = paramSet.expectedSign;
        built(i,:) = {string(paramSet.name), state.Para(3), state.Para(4), ...
            info.g, info.leg, info.phase, info.energy, info.period, info.residual, bg2Columns, ...
            junction.g, junction.leg, junction.phase, junction.energy, junction.period, ...
            string(junction.parent), parentColumns, expected, ...
            sign(info.g) == expected, sign(junction.g) == expected};
    end
    writetable(built, fullfile(cfg.outFolder, 'E1_built_sets.csv'));
end

function RunPath(cfg, spec)
    state0 = E1StartState(spec.startSet);
    Para0 = state0.Para;
    direction = zeros(size(Para0));
    direction(spec.parameter) = spec.sign;
    path = @(s) Para0 + s*direction;
    stem = fullfile(cfg.outFolder, ['E1_path_' spec.name]);
    opts = cfg.bracket;
    opts.ProgressFile = [stem '.csv'];
    result = BracketEvent_Quadruped_v2(@E1Evaluate, state0, path, spec.sEnd, opts);
    save([stem '.mat'], 'result');
    writetable(result.table, opts.ProgressFile);
end

function RunMainPath(cfg, spec)
    state0 = E1MainStartState(spec.startSet);
    route = [spec.via, spec.start];
    nLegs = size(route, 2);
    for leg = 1:nLegs
        origin = state0.Para(3:4);
        target = route(:, leg);
        [state0, carry] = E1MainCarry(state0, target);
        if ~strcmp(carry.status, 'ok')
            error('RunE1:MainCarry', ...
                'Anchor carry for %s failed on leg %d/%d from (J %.9g, ll %.9g) to (J %.9g, ll %.9g). %s', ...
                spec.name, leg, nLegs, origin(1), origin(2), target(1), target(2), carry.message);
        end
    end
    Para0 = state0.Para;
    direction = [0; 0; 1; 0; 0; 0; 0];
    path = @(s) Para0 + s*direction;
    stem = fullfile(cfg.outFolder, ['E1_main_path_' spec.name]);
    opts = cfg.bracket;
    opts.ProgressFile = [stem '.csv'];
    names = {'outcome', 'junctionEnergy', 'junctionG', 'foldSpeed', 'gmin', 'gminSpeed', 'columns'};
    details = table('Size', [0 numel(names)+1], 'VariableTypes', ...
        [{'string'}, repmat({'double'}, 1, numel(names)-1), {'string'}], ...
        'VariableNames', [names, {'message'}]);

    result = BracketEvent_Quadruped_v2(@Evaluate, state0, path, spec.sEnd, opts);
    save([stem '.mat'], 'result');
    writetable(result.table, opts.ProgressFile);
    ends = [result.table(:, {'s', 'J', 'll', 'g', 'status'}), details(:, names), ...
        result.table(:, {'seconds'}), details(:, {'message'})];
    writetable(ends, [stem '_ends.csv']);

    function [g, state, info] = Evaluate(state, Para)
        [g, state, info] = E1MainEvaluate(state, Para);
        details(end+1,:) = {string(info.outcome), info.junctionEnergy, info.junctionG, ...
            info.foldSpeed, info.gmin, info.gminSpeed, info.columns, string(info.message)};
    end
end

function RunMainCurve(cfg, name, direction)
    filename = fullfile(cfg.outFolder, ['E1_main_path_' cfg.mainCurveSeed '.mat']);
    if ~isfile(filename)
        error('RunE1:MissingMainSeed', 'Missing %s. Run RunE1(''main_%s'') first.', ...
            filename, cfg.mainCurveSeed);
    end
    data = load(filename, 'result');
    result = data.result;
    lo = result.lo;
    hi = result.hi;
    if isempty(lo) || isempty(hi) || sign(lo.g)*sign(hi.g) ~= -1
        error('RunE1:MainSeedSigns', 'Seed path %s needs two bracket ends with opposite nonzero signs.', ...
            cfg.mainCurveSeed);
    end
    seed.Para = result.ParaEvent;
    seed.lo = struct('Para', lo.state.Para, 'g', lo.g, 'state', lo.state, 'info', lo.info);
    seed.hi = struct('Para', hi.state.Para, 'g', hi.g, 'state', hi.state, 'info', hi.info);
    seed.plane = [3 4];

    stem = fullfile(cfg.outFolder, ['E1_main_curve_' name]);
    opts = cfg.mainCurve;
    opts.Direction = direction;
    opts.ProgressFile = [stem '.csv'];
    curve = TraceEventCurve_Quadruped_v2(@E1MainEvaluate, seed, opts);
    save([stem '.mat'], 'curve');
    writetable(curve.points, opts.ProgressFile);
    writetable(MainCurveEnds(curve), [stem '_ends.csv']);
end

function ends = MainCurveEnds(curve)
    ends = [curve.points(:, {'J', 'll'}), ...
        MainCurveEndRows(curve.ends, 'lo'), MainCurveEndRows(curve.ends, 'hi')];
end

function rows = MainCurveEndRows(ends, side)
    names = {'J', 'll', 'g', 'outcome', 'junctionG', 'foldSpeed', 'gmin', 'gminSpeed'};
    types = {'double', 'double', 'double', 'string', 'double', 'double', 'double', 'double'};
    rows = table('Size', [numel(ends) numel(names)], 'VariableTypes', types, ...
        'VariableNames', strcat(names, ['_' side]));
    for i = 1:numel(ends)
        item = ends(i).(side);
        info = item.info;
        rows(i,:) = {item.Para(3), item.Para(4), item.g, string(info.outcome), ...
            info.junctionG, info.foldSpeed, info.gmin, info.gminSpeed};
    end
end

function WriteSummary(outFolder)
    files = dir(fullfile(outFolder, 'E1_path_*.mat'));
    n = numel(files);
    fields = {'J', 'll', 'J_lo', 'J_hi', 'energy_lo', 'energy_hi', ...
        'period_lo', 'period_hi', 'g_lo', 'g_hi', 'leg', 'phase'};
    events = [table(strings(n,1), strings(n,1), 'VariableNames', {'name', 'status'}), ...
        array2table(NaN(n,numel(fields)), 'VariableNames', fields)];
    for i = 1:n
        item = load(fullfile(files(i).folder, files(i).name), 'result');
        result = item.result;
        [~, stem] = fileparts(files(i).name);
        events.name(i) = string(extractAfter(stem, 'E1_path_'));
        events.status(i) = string(result.status);
        if strcmp(result.status, 'event')
            events.J(i) = result.ParaEvent(3);
            events.ll(i) = result.ParaEvent(4);
        end
        if isempty(result.lo) || isempty(result.hi), continue; end
        lo = result.lo; hi = result.hi;
        closest = lo;
        if abs(hi.g) < abs(lo.g), closest = hi; end
        events{i,fields(3:end)} = [lo.state.Para(3), hi.state.Para(3), ...
            lo.info.energy, hi.info.energy, lo.info.period, hi.info.period, ...
            lo.g, hi.g, closest.info.leg, closest.info.phase];
    end
    writetable(events, fullfile(outFolder, 'E1_events.csv'));
end

function RunCurve(cfg, name, direction)
    [seed, chain] = CurveSeed(cfg);
    stem = fullfile(cfg.outFolder, ['E1_curve_' name]);
    opts = cfg.curve;
    opts.Direction = direction;
    opts.ProgressFile = [stem '.csv'];
    curve = TraceEventCurve_Quadruped_v2(@E1Evaluate, seed, opts);
    curve.speed = cfg.traceSpeed;
    save([stem '.mat'], 'curve', 'chain');
    writetable(curve.points, opts.ProgressFile);
end

function [seed, chain] = CurveSeed(cfg)
    speedTag = strrep(num2str(cfg.traceSpeed), '.', 'p');
    filename = fullfile(cfg.outFolder, ['E1_seed_' cfg.curveSeed '_v' speedTag '.mat']);
    if isfile(filename)
        data = load(filename, 'seed', 'chain');
        seed = data.seed;
        chain = data.chain;
        return;
    end

    [result, chain] = ChainPath(cfg, cfg.curveSeed);
    if isempty(result)
        error('RunE1:SeedChain', 'Seed path %s failed at speed %g (%s).', ...
            cfg.curveSeed, cfg.traceSpeed, chain.status(end));
    end
    if sign(result.lo.g)*sign(result.hi.g) ~= -1
        error('RunE1:SeedChain', ...
            'Seed path %s at speed %g needs two bracket ends with opposite nonzero signs.', ...
            cfg.curveSeed, cfg.traceSpeed);
    end
    seed.Para = result.ParaEvent;
    seed.lo = struct('Para', result.lo.state.Para, 'g', result.lo.g, ...
        'state', result.lo.state, 'info', result.lo.info);
    seed.hi = struct('Para', result.hi.state.Para, 'g', result.hi.g, ...
        'state', result.hi.state, 'info', result.hi.info);
    seed.plane = [3 4];
    temporary = [tempname(cfg.outFolder) '.mat'];
    cleanup = onCleanup(@() RemoveTemporarySeed(temporary));
    save(temporary, 'seed', 'chain');
    [ok, message] = movefile(temporary, filename, 'f');
    if ~ok
        error('RunE1:SeedChain', 'Could not publish seed file %s. %s', filename, message);
    end
end

function RemoveTemporarySeed(filename)
    if isfile(filename), delete(filename); end
end

function CheckCurves(cfg)
    names = ["up", "down"];
    curves = cell(size(names));
    for i = 1:numel(names)
        filename = fullfile(cfg.outFolder, "E1_curve_" + names(i) + ".mat");
        if ~isfile(filename)
            error('RunE1:MissingCurve', 'Missing curve file %s.', filename);
        end
        data = load(filename, 'curve');
        curves{i} = data.curve;
    end
    for i = 1:numel(names)
        curve = curves{i};
        if ~isfield(curve, 'speed') || curve.speed ~= cfg.traceSpeed
            error('RunE1:CurveSpeed', 'Rerun RunE1(''curve_%s'') to save a curve at BG2 speed %g.', ...
                names(i), cfg.traceSpeed);
        end
    end
    WriteCurvePathEvents(cfg, curves{1}, curves{2});
    WriteCurveSpeeds(cfg, names, curves);
end

function WriteCurvePathEvents(cfg, up, down)
    polyline = [down.points(end:-1:1,:); up.points(2:end,:)];
    ll0 = polyline.ll(1:end-1);
    ll1 = polyline.ll(2:end);
    minLL = min(ll0, ll1);
    maxLL = max(ll0, ll1);
    paths = cfg.curveCheck.Paths(:);
    n = numel(paths);
    ll = NaN(n, 1);
    J_path = NaN(n, 1);
    J_curve = NaN(n, 1);
    status = strings(n, 1);
    for i = 1:n
        [result, chain, pathLL] = ChainPath(cfg, paths{i});
        ll(i) = pathLL;
        status(i) = chain.status(end);
        if isempty(result), continue; end
        J_path(i) = result.ParaEvent(3);
        ll(i) = result.ParaEvent(4);
        j = find(minLL <= ll(i) & ll(i) <= maxLL, 1, 'first');
        if isempty(j), continue; end
        J_curve(i) = polyline.J(j);
        if ll1(j) ~= ll0(j)
            fraction = (ll(i) - ll0(j)) / (ll1(j) - ll0(j));
            J_curve(i) = J_curve(i) + fraction * (polyline.J(j+1) - polyline.J(j));
        end
    end
    dJ = J_curve - J_path;
    checks = table(string(paths), ll, repmat(cfg.traceSpeed, n, 1), J_path, J_curve, dJ, ...
        abs(dJ) <= cfg.curveCheck.PathTolerance, status, ...
        'VariableNames', {'path', 'll', 'speed', 'J_path', 'J_curve', 'dJ', 'pass', 'status'});
    writetable(checks, fullfile(cfg.outFolder, 'E1_curve_path_events.csv'));
end

function [result, chain, ll] = ChainPath(cfg, name)
    data = load(fullfile(cfg.outFolder, ['E1_path_' name '.mat']), 'result');
    lo = data.result.lo;
    start = struct('Para', lo.state.Para, 'state', lo.state);
    ll = start.Para(4);
    D = [0; 0; 1; 0; 0; 0; 0];
    bopts = struct('Step', 0.005, 'MinStep', 0.000625, 'Tolerance', cfg.curve.Tolerance, ...
        'Reach', 0.08, 'Verbose', cfg.curve.Verbose, 'ProgressFile', '');
    [result, chain] = ChainSpeeds(start, D, cfg.seedSpeeds, bopts);
end

function WriteCurveSpeeds(cfg, names, curves)
    check = cfg.curveCheck;
    bopts = struct('Step', check.Step, 'MinStep', check.MinStep, ...
        'Tolerance', check.Tolerance, 'Reach', check.Reach, ...
        'Verbose', cfg.curve.Verbose, 'ProgressFile', '');
    speedFields = {'curve', 'k', 'J', 'll', 'speed', 'status', 'g_start', 'J_event', 'll_event', ...
        'offset', 'evaluations', 'seconds'};
    speedTypes = {'string', 'double', 'double', 'double', 'double', 'string', ...
        'double', 'double', 'double', 'double', 'double', 'double'};
    speed = table('Size', [0 numel(speedFields)], ...
        'VariableTypes', speedTypes, 'VariableNames', speedFields);
    fitFields = {'curve', 'k', 'J', 'll', 'n_ok', 'offset0', 'c', 'p', 'p_at_edge', ...
        'fit_residual', 'J0', 'll0', 'min_speed', 'J_min_speed', 'll_min_speed'};
    fitTypes = {'string', 'double', 'double', 'double', 'double', 'double', 'double', ...
        'double', 'logical', 'double', 'double', 'double', 'double', 'double', 'double'};
    fit = table('Size', [0 numel(fitFields)], ...
        'VariableTypes', fitTypes, 'VariableNames', fitFields);
    speedFile = fullfile(cfg.outFolder, 'E1_curve_speed.csv');
    for i = 1:numel(curves)
        curve = curves{i};
        name = names(i);
        n = height(curve.points);
        indices = unique([1:check.Every:n, n], 'stable');
        if name == "down", indices(indices == 1) = []; end
        for k = indices
            point = curve.points(k,:);
            D = zeros(7,1);
            D(3:4) = [point.n_J; point.n_ll];
            [~, rows] = ChainSpeeds(curve.ends(k).lo, D, check.Speeds, bopts);
            nSpeeds = height(rows);
            rows.curve = repmat(name, nSpeeds, 1);
            rows.k = repmat(point.k, nSpeeds, 1);
            rows.J = repmat(point.J, nSpeeds, 1);
            rows.ll = repmat(point.ll, nSpeeds, 1);
            rows.offset = ([rows.J_event, rows.ll_event] - [point.J, point.ll])*D(3:4);
            speed = [speed; rows(:,speedFields)];
            writetable(speed, speedFile);
            fit(end+1,:) = FitCurveSpeed(name, point, rows, D(3:4), check);
        end
    end
    writetable(fit, fullfile(cfg.outFolder, 'E1_curve_speed_fit.csv'));
end

function [result, rows] = ChainSpeeds(start, D, speeds, bopts)
    reach = bopts.Reach;
    bopts = rmfield(bopts, 'Reach');
    fields = {'speed', 'status', 'g_start', 'J_event', 'll_event', 'evaluations', 'seconds'};
    types = {'double', 'string', 'double', 'double', 'double', 'double', 'double'};
    rows = table('Size', [numel(speeds), numel(fields)], ...
        'VariableTypes', types, 'VariableNames', fields);
    result = [];
    for i = 1:numel(speeds)
        started = tic;
        v = speeds(i);
        state = start.state;
        state.speed = v;
        Pstart = start.Para;
        [g0, state0, info0] = E1Evaluate(state, Pstart);
        % The returned result describes the last speed, even if it failed.
        result = [];
        status = "start-failed";
        J_event = NaN;
        ll_event = NaN;
        evaluations = 1;
        if strcmp(info0.status, 'ok') && isscalar(g0) && isreal(g0) && isfinite(g0)
            sgn = -1;
            if g0 > 0, sgn = 1; end
            path = @(s) Pstart + s*sgn*D;
            trial = BracketEvent_Quadruped_v2(@E1Evaluate, state0, path, reach, bopts);
            status = string(trial.status);
            evaluations = height(trial.table) + 1;
            if status == "event"
                result = trial;
                J_event = result.ParaEvent(3);
                ll_event = result.ParaEvent(4);
                start = struct('Para', result.lo.state.Para, 'state', result.lo.state);
            end
        else
            g0 = NaN;
        end
        rows(i,:) = {v, status, g0, J_event, ll_event, evaluations, toc(started)};
    end
end

function row = FitCurveSpeed(name, point, speed, d, check)
    events = speed(speed.status == "event", :);
    n_ok = height(events);
    offset0 = NaN;
    c = NaN;
    p = NaN;
    p_at_edge = false;
    fit_residual = NaN;
    min_speed = NaN;
    J_min_speed = NaN;
    ll_min_speed = NaN;
    if n_ok > 0
        [min_speed, index] = min(events.speed);
        J_min_speed = events.J_event(index);
        ll_min_speed = events.ll_event(index);
    end
    if n_ok >= check.MinFitSpeeds
        [offset0, c, p, fit_residual] = FitSpeedPower(events.speed, events.offset, check.PowerGrid);
        p_at_edge = p == check.PowerGrid(1) || p == check.PowerGrid(end);
    end
    q0 = [point.J; point.ll] + offset0*d;
    row = {name, point.k, point.J, point.ll, n_ok, offset0, c, p, p_at_edge, ...
        fit_residual, q0(1), q0(2), min_speed, J_min_speed, ll_min_speed};
end
