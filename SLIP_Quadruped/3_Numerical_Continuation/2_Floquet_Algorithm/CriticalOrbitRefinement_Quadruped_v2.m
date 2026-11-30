function [Z_c, info] = CriticalOrbitRefinement_Quadruped_v2(results, bifurcation, fdmOPTS, numOPTS, refineOPTS)
%CRITICALORBITREFINEMENT_QUADRUPED_V2 Locate the periodic orbit where a multiplier crosses.
%   [Z_C, INFO] = CriticalOrbitRefinement_Quadruped_v2(RESULTS, BIFURCATION)
%   takes a 29xN branch and one detection record of
%   FloquetAnalysis_Quadruped_v2 (fields type, columns, mode, multiplier)
%   and returns the 22-entry periodic solution Z_C between the two bracket
%   columns at which the tracked multiplier crosses
%       '+1'       real(lambda) = 1
%       '-1'       real(lambda) = -1
%       'complex'  |lambda| = 1   (upper member of the pair)
%   Orbits inside the bracket are corrected on the branch: for s in [0,1]
%   the anchor A(s) = Z_a + s (Z_b - Z_a) is projected onto the branch with
%   the continuation corrector (periodic residual plus the hyperplane
%   through A(s) normal to Z_b - Z_a, scaled). Their multipliers come from
%   FiniteDifferenceMethod_Quadruped_v2. The test value g(s) is solved for
%   zero by the Illinois (modified regula falsi) method on the signed
%   bracket; the crossing mode is followed by nearest multiplier to the
%   linear prediction between the current bracket ends, the family-tangent
%   multiplier (= 1 along the whole branch) set aside.
%
%   CriticalOrbitRefinement_Quadruped_v2(RESULTS, BIFURCATION, FDMOPTS,
%   NUMOPTS, REFINEOPTS): FDMOPTS go to the FDM, NUMOPTS to fsolve
%   (default Levenberg-Marquardt, TolFun 1e-12). REFINEOPTS fields:
%       TestTolerance      1e-7   stop when |g| is below this
%       BracketTolerance   1e-6   stop when the bracket in s is below this
%       MaxEvaluations     14
%       Verbose            false
%   INFO fields: status ('refined' | 'bracket' | 'no-sign-change' |
%   'evaluation-failed'), type, s, g, dx, lambda (8x1), V (12x8), M (8x8),
%   M12, fdm (FDM info), residual, history (table: s, g, dx, multiplier),
%   bracket_columns, test_ends.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, Phase 4.

    if nargin < 3 || isempty(fdmOPTS), fdmOPTS = struct(); end
    if nargin < 4 || isempty(numOPTS)
        numOPTS = optimset('Algorithm','levenberg-marquardt','Display','off', ...
            'TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
    end
    if nargin < 5 || isempty(refineOPTS), refineOPTS = struct(); end
    opts = RefineSettings(refineOPTS);

    cols = bifurcation.columns;
    Za = EventTimingRegulation(results(1:22,cols(1)));
    Zb = EventTimingRegulation(results(1:22,cols(2)));
    Para = results(23:29,cols(1));
    Zb = SameSheet(Zb, Za, Para);
    d = Zb - Za;
    d(14:21) = Wrapped(Zb(14:21) - Za(14:21), Za(22));
    scale = Scale(Za, Zb);

    Z_c = Za;
    info = struct('status', '', 'type', bifurcation.type, 's', NaN, 'g', NaN, ...
        'dx', NaN, 'lambda', [], 'V', [], 'M', [], 'M12', [], 'fdm', struct(), ...
        'residual', NaN, 'history', table(), 'bracket_columns', cols, 'test_ends', [NaN NaN]);

    %% Bracket ends
    ends = [Evaluate(0), Evaluate(1)];
    if ~ends(1).ok || ~ends(2).ok
        info.status = 'evaluation-failed';
        return;
    end
    target = bifurcation.multiplier(:).';
    [~, ia] = min(abs(WithoutTangent(ends(1).lambda) - target(1)));
    [~, ib] = min(abs(WithoutTangent(ends(2).lambda) - target(end)));
    lo = struct('s', 0, 'g', TestValue(bifurcation.type, ends(1).lambda(ia)), ...
        'mult', ends(1).lambda(ia), 'point', ends(1));
    hi = struct('s', 1, 'g', TestValue(bifurcation.type, ends(2).lambda(ib)), ...
        'mult', ends(2).lambda(ib), 'point', ends(2));
    info.test_ends = [lo.g hi.g];
    history = [lo.s lo.g lo.point.Z(1) lo.mult; hi.s hi.g hi.point.Z(1) hi.mult];
    if sign(lo.g) == sign(hi.g)
        info.status = 'no-sign-change';
        info.history = HistoryTable(history);
        return;
    end

    %% Illinois iteration on the signed bracket
    best = lo; if abs(hi.g) < abs(lo.g), best = hi; end
    side = 0;
    info.status = 'bracket';
    for it = 1:opts.MaxEvaluations
        if abs(best.g) <= opts.TestTolerance
            info.status = 'refined';
            break;
        end
        if hi.s - lo.s <= opts.BracketTolerance
            break;
        end
        s = hi.s - hi.g*(hi.s - lo.s)/(hi.g - lo.g);
        w = hi.s - lo.s;
        s = min(max(s, lo.s + 1e-3*w), hi.s - 1e-3*w);
        p = Evaluate(s);
        if ~p.ok
            s = 0.5*(lo.s + hi.s); p = Evaluate(s);       % one bisection retry
            if ~p.ok
                info.status = 'evaluation-failed';
                break;
            end
        end
        predicted = lo.mult + (s - lo.s)/w*(hi.mult - lo.mult);
        [~, k] = min(abs(WithoutTangent(p.lambda) - predicted));
        cur = struct('s', s, 'g', TestValue(bifurcation.type, p.lambda(k)), 'mult', p.lambda(k), 'point', p);
        history(end+1,:) = [s cur.g p.Z(1) cur.mult]; %#ok<AGROW>
        if opts.Verbose
            fprintf('refine %2d | s=%.8f | g=%+.3e | dx=%.10f\n', it, s, cur.g, p.Z(1));
        end
        if sign(cur.g) == sign(hi.g)
            hi = cur;
            if side == +1, lo.g = lo.g/2; end              % Illinois step
            side = +1;
        else
            lo = cur;
            if side == -1, hi.g = hi.g/2; end
            side = -1;
        end
        if abs(cur.g) < abs(best.g), best = cur; end
    end
    if abs(best.g) <= opts.TestTolerance
        info.status = 'refined';
    end

    p = best.point;
    Z_c = p.Z;
    info.s = best.s; info.g = best.g; info.dx = Z_c(1);
    info.lambda = p.lambda; info.V = p.V; info.M = p.M; info.M12 = p.fdm.M12;
    info.fdm = p.fdm; info.residual = p.residual;
    info.history = HistoryTable(history);

    %% Orbit on the branch at parameter s, with its multipliers
    function p = Evaluate(s)
        p = struct('ok', false, 'Z', [], 'lambda', [], 'V', [], 'M', [], 'fdm', struct(), 'residual', NaN);
        A = Za + s*d;
        A = EventTimingRegulation(A);
        try
            [Z, f, flag] = fsolve(@(z) BranchResidual(z, A, d, scale, Para), A, numOPTS);
        catch
            return;
        end
        Z = EventTimingRegulation(Z);
        r = Residual(Z, Para);
        if flag <= 0 || ~(norm(r, inf) <= AcceptResidual(Z)) || ~all(isfinite(f))
            return;
        end
        [M, lambda, V, fdm] = FiniteDifferenceMethod_Quadruped_v2(Z, Para, fdmOPTS);
        if isempty(M)
            return;
        end
        p = struct('ok', true, 'Z', Z, 'lambda', lambda, 'V', V, 'M', M, 'fdm', fdm, ...
            'residual', norm(r, inf));
    end
end

%% Settings
function opts = RefineSettings(user)
    opts = struct('TestTolerance', 1e-7, 'BracketTolerance', 1e-6, ...
        'MaxEvaluations', 14, 'Verbose', false);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('CriticalOrbitRefinement_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
end

%% Test function
function lambda = WithoutTangent(lambda)
    % The family tangent has multiplier 1 at every orbit of the branch (to
    % about 1e-9). Near a '+1' crossing it is the multiplier nearest the
    % linear prediction, so it is set aside: the crossing mode is chosen
    % from the others. (At the exact root both are 1, either choice is right.)
    [~, t] = min(abs(lambda - 1));
    lambda(t) = NaN;
end

function g = TestValue(type, lambda)
    switch type
        case '+1'
            g = real(lambda) - 1;
        case '-1'
            g = real(lambda) + 1;
        otherwise                                   % complex pair on |lambda| = 1
            g = abs(lambda) - 1;
    end
end

%% Branch geometry
function Zb = SameSheet(Zb, Za, Para)
    % Both bracket ends must be written at the same apex of their orbits.
    pa = mod(Za(14), Za(22))/Za(22); pb = mod(Zb(14), Zb(22))/Zb(22);
    if abs(mod(pa - pb + 0.5, 1) - 0.5) <= 0.05
        return;
    end
    moved = PoincareSectionRegulation([Zb; Para], struct('Rule', 'target', 'TargetPhaseBL', pa));
    Zb = EventTimingRegulation(moved(1:22));
end

function r = BranchResidual(z, A, d, scale, Para)
    dz = z - A;
    dz(14:21) = Wrapped(dz(14:21), A(22));
    r = [Residual(z, Para); dot(dz./scale, d./scale)];
end

function r = Residual(z, Para)
    r = Quadrupedal_ZeroFun_v2(z(:).', Para(:).', 'skipSolve');
    r = r(:);
end

function tol = AcceptResidual(Z)
    tol = 1e-9;
    if Z(1) >= 15, tol = 1e-6; end
end

function dt = Wrapped(dt, T)
    dt = mod(dt + 0.5*T, T) - 0.5*T;
end

function scale = Scale(Za, Zb)
    % Same scaling as the continuation corrector (LocalScaleVector).
    T = mean([Za(22) Zb(22)]);
    scale = [10; 1; 1; 0.5; 0.5; 0.3*ones(8,1); max(0.05, 0.25*T)*ones(8,1); max(0.1, 0.5*T)];
end

function H = HistoryTable(h)
    H = table(h(:,1), h(:,2), h(:,3), h(:,4), 'VariableNames', {'s', 'g', 'dx', 'multiplier'});
end
