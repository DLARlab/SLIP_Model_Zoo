function [Z_b, info] = RuleBoundaryRefinement_Quadruped_v2(results, columns, rule, numOPTS, refineOPTS)
%RULEBOUNDARYREFINEMENT_QUADRUPED_V2 Locate the orbit on a branch where a contact rule changes verdict.
%   [Z_B, INFO] = RuleBoundaryRefinement_Quadruped_v2(RESULTS, COLUMNS, RULE)
%   takes a 29xN branch, two columns [a b] between which the verdict of RULE
%   (ContactAdmissibility) changes, and returns the 22-entry periodic
%   solution Z_B on the branch where the rule's test value is zero:
%       'push'     g = min over legs of three measures, each positive while
%                  the leg pushes: the compression rate -dlen/dt at
%                  touchdown, the extension rate dlen/dt at liftoff (the
%                  force k(l - len) is zero at both ends, so a leg starts or
%                  ends stance pulling exactly when one of them is negative),
%                  and the smallest force/(k l) in stance phases 0.02-0.98
%       'retract'  g = max over legs of sign(v)*dalpha at touchdown, v the
%                  mean speed at the bracket ends (D5: retracting when g < 0)
%       'forward'  g = mean speed
%   Orbits between the columns are corrected on the branch as in
%   CriticalOrbitRefinement_Quadruped_v2 (the anchor A(s) = Z_a + s (Z_b -
%   Z_a), periodic residual plus the hyperplane through A(s)); g(s) is solved
%   for zero by the Illinois method on the signed bracket.
%
%   RuleBoundaryRefinement_Quadruped_v2(RESULTS, COLUMNS, RULE, NUMOPTS,
%   REFINEOPTS): NUMOPTS go to fsolve (default Levenberg-Marquardt, TolFun
%   1e-12). REFINEOPTS fields:
%       TestTolerance      1e-8   stop when |g| is below this
%       BracketTolerance   1e-9   stop when the bracket in s is below this
%       MaxEvaluations     30
%       Verbose            false
%   INFO fields: status ('refined' | 'bracket' | 'jump' | 'no-sign-change'
%   | 'evaluation-failed'; 'jump': the bracket closed on two orbits with g
%   of opposite signs, the verdict changes without g passing through zero),
%   rule, s, g, leg (the leg that sets g: 1 BL, 2 FL,
%   3 BR, 4 FR), phase ('push' only: 0 touchdown, 1 liftoff, else the
%   stance phase of the smallest force),
%   dx, meanSpeed, energy, residual, history (table: s, g, dx, leg),
%   bracket_columns, test_ends, bracket (s, g, dx and Z of the last
%   bracket ends).
%
%   See also ContactAdmissibility, CriticalOrbitRefinement_Quadruped_v2.

    if nargin < 4 || isempty(numOPTS)
        numOPTS = optimset('Algorithm','levenberg-marquardt','Display','off', ...
            'TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
    end
    if nargin < 5 || isempty(refineOPTS), refineOPTS = struct(); end
    opts = RefineSettings(refineOPTS);
    rule = validatestring(rule, {'push', 'retract', 'forward'});

    Za = EventTimingRegulation(results(1:22,columns(1)));
    Zb = EventTimingRegulation(results(1:22,columns(2)));
    Para = results(23:29,columns(1));
    Zb = SameSheet(Zb, Za, Para);
    d = Zb - Za;
    d(14:21) = Wrapped(Zb(14:21) - Za(14:21), Za(22));
    scale = Scale(Za, Zb);
    direction = 1;
    if strcmp(rule, 'retract')
        adm = ContactAdmissibility(results(:, columns));
        direction = sign(sum(adm.meanSpeed));
    end

    Z_b = Za;
    info = struct('status', '', 'rule', rule, 's', NaN, 'g', NaN, 'leg', NaN, 'phase', NaN, ...
        'dx', NaN, 'meanSpeed', NaN, 'energy', NaN, 'residual', NaN, 'history', table(), ...
        'bracket_columns', columns, 'test_ends', [NaN NaN], 'bracket', struct());

    ends = [Evaluate(0), Evaluate(1)];
    if ~ends(1).ok || ~ends(2).ok
        info.status = 'evaluation-failed';
        return;
    end
    lo = ends(1); hi = ends(2);
    info.test_ends = [lo.g hi.g];
    history = [lo.s lo.g lo.Z(1) lo.leg; hi.s hi.g hi.Z(1) hi.leg];
    if sign(lo.g) == sign(hi.g)
        info.status = 'no-sign-change';
        info.history = HistoryTable(history);
        return;
    end

    best = lo; if abs(hi.g) < abs(lo.g), best = hi; end
    side = 0;
    info.status = 'bracket';
    glo = lo.g; ghi = hi.g;
    for it = 1:opts.MaxEvaluations
        if abs(best.g) <= opts.TestTolerance || hi.s - lo.s <= opts.BracketTolerance
            break;
        end
        s = hi.s - ghi*(hi.s - lo.s)/(ghi - glo);
        w = hi.s - lo.s;
        s = min(max(s, lo.s + 1e-3*w), hi.s - 1e-3*w);
        p = Evaluate(s);
        if ~p.ok
            p = Evaluate(0.5*(lo.s + hi.s));
            if ~p.ok
                info.status = 'evaluation-failed';
                break;
            end
        end
        history(end+1,:) = [p.s p.g p.Z(1) p.leg]; %#ok<AGROW>
        if opts.Verbose
            fprintf('boundary %2d | s=%.10f | g=%+.3e | dx=%.10f | leg %d\n', it, p.s, p.g, p.Z(1), p.leg);
        end
        if sign(p.g) == sign(ghi)
            hi = p; ghi = p.g;
            if side == +1, glo = glo/2; end
            side = +1;
        else
            lo = p; glo = p.g;
            if side == -1, ghi = ghi/2; end
            side = -1;
        end
        if abs(p.g) < abs(best.g), best = p; end
    end
    if abs(best.g) <= opts.TestTolerance
        info.status = 'refined';
    elseif hi.s - lo.s <= 1e-5
        info.status = 'jump';                          % g changes sign without passing through zero
    end
    info.bracket = struct('s', [lo.s hi.s], 'g', [lo.g hi.g], 'dx', [lo.Z(1) hi.Z(1)], 'Z', [lo.Z hi.Z]);

    Z_b = best.Z;
    info.s = best.s; info.g = best.g; info.leg = best.leg;
    if strcmp(rule, 'push'), info.phase = best.m.phase; end
    info.dx = Z_b(1); info.meanSpeed = best.m.meanSpeed; info.energy = best.m.energy;
    info.residual = best.residual;
    info.history = HistoryTable(history);

    function p = Evaluate(s)
        p = struct('ok', false, 's', s, 'Z', [], 'g', NaN, 'leg', NaN, 'm', struct(), 'residual', NaN);
        A = EventTimingRegulation(Za + s*d);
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
        m = ContactMargins_Quadruped_v2(Z, Para);
        if ~m.valid, return; end
        switch rule
            case 'push',    g = m.pull; leg = m.pullLeg;
            case 'retract', [g, leg] = max(direction*m.tdRate);
            case 'forward', g = m.meanSpeed; leg = NaN;
        end
        p = struct('ok', true, 's', s, 'Z', Z, 'g', g, 'leg', leg, 'm', m, 'residual', norm(r, inf));
    end
end

%% Settings
function opts = RefineSettings(user)
    opts = struct('TestTolerance', 1e-8, 'BracketTolerance', 1e-9, 'MaxEvaluations', 30, 'Verbose', false);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('RuleBoundaryRefinement_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
end

%% Branch geometry (as in CriticalOrbitRefinement_Quadruped_v2)
function Zb = SameSheet(Zb, Za, Para)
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
    T = mean([Za(22) Zb(22)]);
    scale = [10; 1; 1; 0.5; 0.5; 0.3*ones(8,1); max(0.05, 0.25*T)*ones(8,1); max(0.1, 0.5*T)];
end

function H = HistoryTable(h)
    H = table(h(:,1), h(:,2), h(:,3), h(:,4), 'VariableNames', {'s', 'g', 'dx', 'leg'});
end
