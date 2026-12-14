function CheckE1()
%CHECKE1 Verify E1 margins, tracking, curve tracing and descent to BIP.
%   CheckE1() prints a PASS or FAIL for each of the sixteen checks,
%   including the power-law speed fit and the tree's BG2 descent, and
%   throws if any failed.
%   Use with the quadruped code folders on the MATLAB path.
%
%   See also RunE1, E1StartState, E1Evaluate, E1MainEvaluate, FitSpeedPower,
%   RuleBoundaryRefinement_Quadruped_v2.

    cfg = EventMapSettings();
    branchFile = fullfile(cfg.dataRoot, '10_20_2', 'C0', 'C0_BIPE0_10_20_2.mat');
    mainAnchor = [];
    mainAnchorError = [];
    checks = {@() CheckPushBoundary(branchFile), @() CheckPushSigns(branchFile), ...
        @() CheckBuiltSets(cfg.sets), @CheckSameParameter, @CheckParameterStep, ...
        @() CheckFixedSpeedSets(cfg.sets), @CheckFixedSpeedMargins, ...
        @CheckFixedSpeedStep, @() CheckCurveEdge(cfg.curve), @() CheckCurveLost(cfg.curve), ...
        @CheckSpeedPowerFit, @() CheckMainPush(MainAnchor()), ...
        @() CheckMainFold(MainAnchor()), @() CheckMainPull(MainAnchor()), ...
        @() CheckMainCarry(MainAnchor(), cfg.main.AnchorSpeed), ...
        @() CheckMainAtLL1(MainAnchor())};
    labels = {'push boundary at columns 420-421', 'push verdicts along BIP', ...
        'junction signs at the four sets', 'same-parameter tracking', ...
        'tracking from J = 0.85 to 0.86', 'fixed-speed BG2 at the four sets', ...
        'fixed-speed and junction margins at ll = 0.70 and 0.80', ...
        'fixed-speed tracking from J = 0.85 to 0.87', ...
        'synthetic curve traced to the ll = 1 edge', ...
        'synthetic curve lost where evaluations fail', 'power-law speed fit', ...
        'tree BG2 reaches BIP pushing at J = 1.0', ...
        'tree BG2 folds above zero speed at J = 1.034', ...
        'tree BG2 reaches BIP with pulling on descent at J = 1.025', ...
        'anchor carried to (1.10, 1.0) via (1.0, 1.0)', ...
        'tree BG2 reaches BIP pushing at (1.20, 1.0)'};
    failed = 0;
    for i = 1:numel(checks)
        try
            checks{i}();
            fprintf('PASS %d %s\n', i, labels{i});
        catch ME
            fprintf('FAIL %d %s (%s)\n', i, labels{i}, ME.message);
            failed = failed + 1;
        end
    end
    if failed > 0
        error('CheckE1:Failed', '%d of %d E1 checks failed.', failed, numel(checks));
    end

    function state = MainAnchor()
        if isempty(mainAnchor) && isempty(mainAnchorError)
            try
                mainAnchor = E1MainStartState('10_20_1_ll0p8');
            catch ME
                mainAnchorError = ME;
            end
        end
        if ~isempty(mainAnchorError), rethrow(mainAnchorError); end
        state = mainAnchor;
    end
end

function CheckPushBoundary(branchFile)
    data = load(branchFile, 'results');
    [~, info] = RuleBoundaryRefinement_Quadruped_v2(data.results, [420 421], 'push');
    assert(strcmp(info.status, 'refined') && abs(info.s - 0.361485190511) <= 1e-9 ...
        && info.leg == 3 && info.phase == 0 && abs(info.energy - 1.01742869241) <= 1e-9 ...
        && abs(info.g) <= 1e-8, ...
        'status=%s, s=%.15g, leg=%g, phase=%.15g, energy=%.15g, g=%.15g.', ...
        info.status, info.s, info.leg, info.phase, info.energy, info.g);
end

function CheckPushSigns(branchFile)
    data = load(branchFile, 'results');
    R = data.results;
    adm = ContactAdmissibility(R);
    pull = NaN(1,size(R,2));
    for i = 1:size(R,2)
        m = ContactMargins_Quadruped_v2(R(1:22,i), R(23:29,i));
        pull(i) = m.pull;
    end
    tested = abs(pull) > 1e-4;
    mismatch = find(tested & (~adm.valid | (pull > 0) ~= adm.push));
    assert(any(tested), 'No columns had |pull| > 1e-4.');
    assert(isempty(mismatch), 'Push verdicts disagreed at columns %s.', mat2str(mismatch));
end

function CheckBuiltSets(sets)
    g = NaN(size(sets));
    for i = 1:numel(sets)
        [~, info] = E1JunctionState(sets(i).name);
        g(i) = info.g;
    end
    expected = [sets.expectedSign];
    assert(all(sign(g) == expected), 'Junction margins were %s, with expected signs %s.', ...
        mat2str(g), mat2str(expected));
end

function CheckSameParameter()
    [state0, start] = E1JunctionState('10_20_0p85_ll0p7');
    [g, state, info] = E1JunctionEvaluate(state0, state0.Para);
    dE = abs(state.energy - state0.energy);
    assert(strcmp(info.status, 'ok') && dE <= 1e-5 && sign(g) == sign(start.g), ...
        'status=%s, |energy change|=%.15g, g=%.15g (stored g=%.15g).', ...
        info.status, dE, g, start.g);
end

function CheckParameterStep()
    state0 = E1JunctionState('10_20_0p85_ll0p7');
    Para = state0.Para;
    Para(3) = 0.86;
    [~, state, info] = E1JunctionEvaluate(state0, Para);
    dE = abs(state.energy - state0.energy);
    assert(strcmp(info.status, 'ok') && dE < 0.01, ...
        'status=%s, |energy change|=%.15g.', info.status, dE);
end

function CheckFixedSpeedSets(sets)
    for i = 1:numel(sets)
        [~, info] = E1StartState(sets(i).name);
        assert(info.residual <= 1e-9 && abs(info.meanSpeed - 0.01) <= 1e-9 ...
            && sign(info.g) == sets(i).expectedSign, ...
            '%s gave residual=%.15g, meanSpeed=%.15g, g=%.15g (expected sign %+d).', ...
            sets(i).name, info.residual, info.meanSpeed, info.g, sets(i).expectedSign);
    end
end

function CheckFixedSpeedMargins()
    for name = ["10_20_0p85_ll0p7", "10_20_1_ll0p8"]
        [~, info] = E1StartState(name);
        junction = info.junction;
        assert(sign(info.g) == sign(junction.g) && abs(info.g - junction.g) <= 3e-4, ...
            '%s gave fixed-speed g=%.15g and junction g=%.15g.', name, info.g, junction.g);
    end
end

function CheckFixedSpeedStep()
    state0 = E1StartState('10_20_0p85_ll0p7');
    Para = state0.Para;
    Para(3) = 0.87;
    [~, ~, info] = E1Evaluate(state0, Para);
    assert(strcmp(info.status, 'ok') && info.residual <= 1e-9, ...
        'status=%s, residual=%.15g.', info.status, info.residual);
end

function CheckCurveEdge(opts)
    curve = SyntheticCurve(opts, Inf);
    points = curve.points;
    assert(strcmp(curve.status, 'edge'), '%s', curve.message);
    assert(abs(points.ll(end) - 1) <= 1e-12 && abs(points.J(end) - 1.105) <= 1e-3, ...
        'Last point was (J, ll) = (%.15g, %.15g).', points.J(end), points.ll(end));
    assert(all(abs(points.J - SyntheticCriticalJ(points.ll)) <= 1e-3), ...
        'A point was more than 1e-3 from the analytic J at its ll.');
    assert(height(points) >= 6, 'Only %d points were accepted.', height(points));
    assert(all(points.width <= 1e-3 + 1e-12), 'Largest bracket width was %.15g.', max(points.width));
end

function CheckCurveLost(opts)
    curve = SyntheticCurve(opts, 0.9);
    assert(strcmp(curve.status, 'lost'), '%s', curve.message);
    ll = curve.points.ll(end);
    assert(ll > 0.85 && ll <= 0.9, 'Last accepted ll was %.15g.', ll);
    assert(isequal(size(curve.failedAt), [7 1]) && curve.failedAt(4) > 0.9, ...
        'Expected failedAt to be a 7x1 parameter vector with ll > 0.9.');
    assert(strcmp(curve.failedStatus, 'failed'), 'Last failure status was %s.', curve.failedStatus);
end

function curve = SyntheticCurve(opts, failAbove)
    Para = [10; 20; 1; 0.7; 0; 0.5; 1];
    Plo = Para;
    Phi = Para;
    Plo(3) = 0.9995;
    Phi(3) = 1.0005;
    seed = struct('Para', Para, ...
        'lo', struct('Para', Plo, 'g', 5e-4, 'state', struct('Para', Plo)), ...
        'hi', struct('Para', Phi, 'g', -5e-4, 'state', struct('Para', Phi)));
    opts.Direction = 1;
    opts.Verbose = false;
    opts.ProgressFile = '';
    curve = TraceEventCurve_Quadruped_v2(@Evaluate, seed, opts);

    function [g, state, info] = Evaluate(state, P)
        info = struct('status', 'ok', 'seconds', 0);
        if P(4) > failAbove
            g = NaN;
            info.status = 'failed';
            return;
        end
        g = SyntheticCriticalJ(P(4)) - P(3);
        state = struct('Para', P);
    end
end

function J = SyntheticCriticalJ(ll)
    J = 1 + 0.2*(ll - 0.7) + 0.5*(ll - 0.7).^2;
end

function CheckSpeedPowerFit()
    v = [0.01 0.005 0.0025 0.00125 0.000625 0.0003125];
    offset = 0.03 - 1.5*v.^0.6;
    grid = 0.1:0.01:2;
    [a, c, p, r] = FitSpeedPower(v, offset, grid);
    assert(abs(a - 0.03) <= 1e-9 && abs(c + 1.5) <= 1e-7 && ...
        abs(p - 0.6) <= 1e-12 && r <= 1e-12, ...
        'a=%.15g, c=%.15g, p=%.15g, residual=%.15g.', a, c, p, r);

    tooFew = false;
    try
        FitSpeedPower(v(1:2), offset(1:2), grid);
    catch ME
        if ~strcmp(ME.identifier, 'FitSpeedPower:TooFew'), rethrow(ME); end
        tooFew = true;
    end
    assert(tooFew, 'Expected FitSpeedPower:TooFew for two pairs.');
end

function CheckMainPush(anchor)
    [g, ~, info] = E1MainEvaluate(anchor, anchor.Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'joins') && ...
        abs(info.junctionEnergy - 0.815520) <= 2e-4 && info.junctionG > 0 && g > 0, ...
        'status=%s, outcome=%s, junction energy=%.9g, junction g=%.9g, g=%.9g.', ...
        info.status, info.outcome, info.junctionEnergy, info.junctionG, g);
end

function CheckMainFold(anchor)
    Para = anchor.Para;
    Para(3) = 1.034;
    [g, ~, info] = E1MainEvaluate(anchor, Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'folds') && ...
        info.foldSpeed >= 0.06 && info.foldSpeed <= 0.11 && g < 0, ...
        'status=%s, outcome=%s, fold speed=%.9g, g=%.9g.', ...
        info.status, info.outcome, info.foldSpeed, g);
end

function CheckMainPull(anchor)
    Para = anchor.Para;
    Para(3) = 1.025;
    [g, ~, info] = E1MainEvaluate(anchor, Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'joins') && ...
        info.junctionG > 0 && g < 0, ...
        'status=%s, outcome=%s, junction g=%.9g, g=%.9g.', ...
        info.status, info.outcome, info.junctionG, g);
end

function CheckMainCarry(anchor, anchorSpeed)
    target = [1.10; 1.0];
    [state, info] = E1MainCarry(anchor, [1.0; 1.0]);
    assert(strcmp(info.status, 'ok'), 'Carry to (1.0, 1.0) failed. %s', info.message);
    [state, info] = E1MainCarry(state, target);
    assert(strcmp(info.status, 'ok'), 'Carry to (1.10, 1.0) failed. %s', info.message);
    assert(isequal(state.Para(3:4), target), ...
        'Final (J, ll) was (%.17g, %.17g).', state.Para(3), state.Para(4));
    assert(state.speed == anchorSpeed, ...
        'Final target speed was %.17g (expected %.17g).', state.speed, anchorSpeed);
end

function CheckMainAtLL1(anchor)
    [state, carry] = E1MainCarry(anchor, [1.0; 1.0]);
    assert(strcmp(carry.status, 'ok'), 'Carry to (1.0, 1.0) failed. %s', carry.message);
    [state, carry] = E1MainCarry(state, [1.20; 1.0]);
    assert(strcmp(carry.status, 'ok'), 'Carry to (1.20, 1.0) failed. %s', carry.message);
    [g, ~, info] = E1MainEvaluate(state, state.Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'joins') && ...
        g > 0 && abs(info.junctionEnergy - 1.0191) <= 1e-3, ...
        'status=%s, outcome=%s, g=%.9g, junction energy=%.9g, seed ratio=%.9g. %s', ...
        info.status, info.outcome, g, info.junctionEnergy, info.seedRatio, info.message);
end
