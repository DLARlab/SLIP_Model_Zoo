function CheckE2()
%CHECKE2 Verify E2 crossing states, tracking, daughter outcomes and tracing.
%   CheckE2() prints a PASS or FAIL for each of nine checks and throws
%   CheckE2:Failed if any failed. Use with the quadruped code folders on
%   the MATLAB path.
%
%   See also RunE2, E2StartState, E2Evaluate, TraceEventCurve_Quadruped_v2.

    cfg = EventMapSettings();
    checks = {@() CheckStarts(cfg.sets), @() CheckZeroStep(cfg.e2.track), ...
        @CheckFast, @CheckReturned, @CheckCarry, @CheckPlane, ...
        @() CheckCircle(true), @() CheckCircle(false), @CheckBracketGrowth};
    labels = {'crossings at the four stored sets', 'zero-step crossing tracking', ...
        'FG3 at (1.0, 0.80)', 'FG2 at (2.0, 1.0)', ...
        'crossing carried to (1.9, 1.0)', 'only J and ll may vary', ...
        'synthetic circle closes', 'synthetic circle reaches MaxPoints with CloseLoops false', ...
        'step grows within the bracket resolution'};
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
        error('CheckE2:Failed', '%d of %d E2 checks failed.', failed, numel(checks));
    end
end

function CheckStarts(sets)
    for i = 1:numel(sets)
        [state, info] = E2StartState(sets(i).name);
        speeds = [3.5 4.2];
        if strcmp(sets(i).name, '10_20_2'), speeds = [2.8 3.1]; end
        assert(state.multiplier(1) < 1 && state.multiplier(2) > 1 && ...
            info.speed >= speeds(1) && info.speed <= speeds(2), ...
            '%s gave multiplier %s and crossing speed %.9g (expected [%g, %g]).', ...
            sets(i).name, mat2str(state.multiplier, 12), info.speed, speeds(1), speeds(2));
    end
end

function CheckZeroStep(opts)
    stored = E2StartState('10_20_1_ll0p8');
    [state, info] = TrackCrossing_Quadruped_v2(stored, stored.Para, opts);
    jump = norm(state.Zc(1:21) - stored.Zc(1:21));
    dE = abs(state.energy - stored.energy);
    assert(strcmp(info.status, 'ok') && jump < 1e-8 && dE < 1e-8, ...
        'status=%s, state change=%.15g, energy change=%.15g. %s', ...
        info.status, jump, dE, info.message);
end

function CheckFast()
    state = E2StartState('10_20_1_ll0p8');
    [g, ~, info] = E2Evaluate(state, state.Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'FG3') && g == 1, ...
        'status=%s, outcome=%s, g=%g. %s', info.status, info.outcome, g, info.message);
end

function CheckReturned()
    state = E2StartState('10_20_2');
    [g, ~, info] = E2Evaluate(state, state.Para);
    assert(strcmp(info.status, 'ok') && strcmp(info.outcome, 'FG2') && g == -1 && ...
        info.endSpeed >= 0.30 && info.endSpeed <= 0.38, ...
        'status=%s, outcome=%s, g=%g, end speed=%.9g. %s', ...
        info.status, info.outcome, g, info.endSpeed, info.message);
end

function CheckCarry()
    state = E2StartState('10_20_2');
    [state, info] = E2Carry(state, [1.9; 1.0]);
    adm = ContactAdmissibility([state.Zc; state.Para]);
    assert(strcmp(info.status, 'ok') && abs(adm.meanSpeed - 3.0064) <= 0.005, ...
        'status=%s, crossing speed=%.9g (expected 3.0064). %s', ...
        info.status, adm.meanSpeed, info.message);
end

function CheckPlane()
    state = E2StartState('10_20_1_ll0p8');
    Para = state.Para;
    Para(1) = Para(1) + 1;
    try
        E2Evaluate(state, Para);
    catch ME
        if strcmp(ME.identifier, 'E2Evaluate:Plane'), return; end
        rethrow(ME);
    end
    error('CheckE2:PlaneGuard', 'Expected E2Evaluate:Plane for a change in kl.');
end

function CheckCircle(closeLoops)
    center = [1.8; 0.9];
    radius = 0.15;
    Para = [10; 20; center(1) + radius; center(2); 0; 0.5; 1];
    Plo = Para;
    Phi = Para;
    Plo(3) = Plo(3) - 5e-4;
    Phi(3) = Phi(3) + 5e-4;
    seed = struct('Para', Para, ...
        'lo', struct('Para', Plo, 'g', 1, 'state', []), ...
        'hi', struct('Para', Phi, 'g', -1, 'state', []));
    opts = struct('Step', 0.04, 'MaxStep', 0.08, 'MinStep', 0.005, ...
        'NormalStep', 0.02, 'MaxNormal', 0.12, 'Tolerance', 2e-3, ...
        'Bounds', [1.5 2.5; 0.6 1.25], 'MaxPoints', 40, ...
        'Names', {{'J','ll'}}, 'Verbose', false);
    if closeLoops
        expected = 'closed';
    else
        opts.CloseLoops = false;
        expected = 'max-points';
    end
    evaluate = @(state, P) CircleSign(state, P, center, radius);
    curve = TraceEventCurve_Quadruped_v2(evaluate, seed, opts);
    assert(strcmp(curve.status, expected), 'Expected %s, got %s. %s', ...
        expected, curve.status, curve.message);
    if closeLoops
        distance = vecnorm(curve.points{:,{'J','ll'}} - center.', 2, 2);
        assert(all(abs(distance - radius) <= 0.01), ...
            'Largest distance from the circle was %.9g.', max(abs(distance - radius)));
    else
        assert(height(curve.points) == opts.MaxPoints, ...
            'Expected %d points, got %d.', opts.MaxPoints, height(curve.points));
    end
end

function [g, state, info] = CircleSign(state, Para, center, radius)
    g = 2*(sum((Para(3:4) - center).^2) < radius^2) - 1;
    info = struct('status', 'ok');
end

function CheckBracketGrowth()
    Para = [10; 20; 1.8; 0.9; 0; 0.5; 1];
    Plo = Para;
    Phi = Para;
    Plo(4) = Plo(4) + 2.5e-4;
    Phi(4) = Phi(4) - 2.5e-4;
    seed = struct('Para', Para, ...
        'lo', struct('Para', Plo, 'g', 1, 'state', []), ...
        'hi', struct('Para', Phi, 'g', -1, 'state', []));
    opts = struct('Step', 0.01, 'MinStep', 0.005, 'MaxStep', 0.08, ...
        'NormalStep', 0.02, 'MaxNormal', 0.12, 'Tolerance', 5e-3, ...
        'Bounds', [1.5 2.5; 0.6 1.25], 'MaxPoints', 12, ...
        'Names', {{'J','ll'}}, 'Verbose', false, 'CloseLoops', false);
    defaultCurve = TraceEventCurve_Quadruped_v2(@LineSign, seed, opts);
    opts.GrowWithBracket = true;
    growingCurve = TraceEventCurve_Quadruped_v2(@LineSign, seed, opts);
    largestStep = max(growingCurve.points.h);
    assert(largestStep >= 0.04, 'Largest accepted step was %.9g (expected at least 0.04).', largestStep);

    opts.GrowWithBracket = false;
    fixedCurve = TraceEventCurve_Quadruped_v2(@LineSign, seed, opts);
    % Compare every point field except the measured elapsed time.
    assert(isequaln(removevars(defaultCurve.points, 'seconds'), ...
        removevars(fixedCurve.points, 'seconds')), ...
        'Default trace differs from the trace with GrowWithBracket false.');
end

function [g, state, info] = LineSign(state, Para)
    gap = Para(4) - (0.9 + 0.2*(Para(3) - 1.8));
    assert(gap ~= 0, 'Synthetic evaluation landed exactly on the line.');
    g = 2*(gap > 0) - 1;
    info = struct('status', 'ok');
end
