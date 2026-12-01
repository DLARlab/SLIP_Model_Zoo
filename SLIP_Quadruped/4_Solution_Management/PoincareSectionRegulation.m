function [results, info] = PoincareSectionRegulation(results, regOPTS)
%POINCARESECTIONREGULATION Write each periodic solution at its canonical apex.
%   [RESULTS, INFO] = PoincareSectionRegulation(RESULTS) takes a 29xN branch
%   (one solution per column: X(1:13), E(1:9), Para(1:7)) and returns the
%   same orbits written at their canonical apex (Rule 'option2', the default):
%       BD2-type orbit (hind and fore mid-stances 0.3-0.7 of a stride
%       apart, the criterion of the original gait classifier, see Regime):
%           apex with the largest pitch rate dphi;
%       any other orbit: highest apex;
%       values within TieTolerance: apex followed soonest by BL touchdown.
%   A moved solution is re-anchored (state at the apex, event times shifted
%   by the apex time), wrapped by EventTimingRegulation and polished with
%   the unchanged residual Quadrupedal_ZeroFun_v2(...,'skipSolve'). The
%   Newton polish reuses its Jacobian along the branch (chord Newton) and
%   takes minimum-norm steps, so it does not drift along the orbit family.
%
%   PoincareSectionRegulation(RESULTS, REGOPTS) overrides defaults:
%       Rule                'option2' (default) | 'highest' | 'target'
%       TargetPhaseBL       phase(s) to follow when Rule = 'target'
%                           (apex.phase_to_BL_TD; scalar or 1xN)
%       IncludeHeightMinima false  (Rule 'target' only: height minima,
%                           dy = 0 with ddy > 0, are candidates too;
%                           used by continuation, never for stored results)
%       TieTolerance        1e-8
%       TransversalityTol   1e-2   (R1: ddy <= -TransversalityTol)
%       EventGapTol         1e-4   (R2: event distance >= EventGapTol*T)
%       Polish              true
%       PolishTolerance     1e-12  (target residual, inf-norm)
%       AcceptResidual      1e-9   (a moved column is accepted below this)
%       MaxNewtonIterations 8
%       Verbose             false
%   INFO(j) reports the status, rule, regime, apex table, chosen apex, time
%   shift theta, regularity flags and residuals of column j. Status is
%   'canonical' (already there), 'shifted', 'polish-failed' (column left
%   unchanged), 'no-apex' or 'integration-failed'.
%
%   See also ApexStructure, EventTimingRegulation, Gait_Identification.

    if nargin < 2 || isempty(regOPTS)
        regOPTS = struct();
    end
    opts = RegulationSettings(regOPTS);
    if size(results,1) ~= 29
        error('PoincareSectionRegulation:InvalidResults', ...
            'results must be 29xN: X(1:13), E(1:9), Para(1:7) per column.');
    end

    N = size(results,2);
    info = repmat(EmptyInfo(opts), 1, N);
    J = [];                                  % chord Jacobian, reused along the branch
    for j = 1:N
        Z = results(1:22,j); Para = results(23:29,j);
        rec = EmptyInfo(opts);
        try
            if opts.IncludeHeightMinima && strcmp(opts.Rule, 'target')
                [apex, stride, nadir] = ApexStructure(Z, Para, [], ...
                    [opts.TransversalityTol opts.EventGapTol]);
                apex = [apex, nadir]; %#ok<AGROW>
            else
                [apex, stride] = ApexStructure(Z, Para, [], ...
                    [opts.TransversalityTol opts.EventGapTol]);
            end
        catch ME
            rec.status = ['integration-failed: ' ME.message];
            info(j) = rec;
            continue;
        end
        rec.residual_before = norm(stride.residual, inf);
        rec.n_apex = numel(apex);
        rec.apex = ApexTable(apex);
        if isempty(apex)
            rec.status = 'no-apex';
            info(j) = rec;
            continue;
        end
        [rec.regime, rec.abbr] = Regime(Z);
        k = SelectApex(apex, rec.regime, opts, TargetFor(opts, j));
        a = apex(k);
        rec.chosen = k; rec.theta = a.t;
        rec.R1 = a.R1; rec.R2 = a.R2; rec.regular = a.regular;
        rec.ddy = a.ddy; rec.event_gap = a.event_gap; rec.n_stance = a.n_stance;

        if a.is_start
            rec.status = 'canonical';
            rec.residual_after = rec.residual_before;
        else
            Zc = EventTimingRegulation(a.Z);
            rec.residual_candidate = norm(Residual(Zc, Para), inf);
            Zp = Zc; rp = rec.residual_candidate;
            if opts.Polish
                [Zp, rp, J] = PolishSolution(Zc, Para, J, opts);
            end
            rec.residual_after = rp;
            if rp <= opts.AcceptResidual
                results(1:22,j) = EventTimingRegulation(Zp);
                rec.status = 'shifted';
                rec.shifted = true;
                rec.polish_drift = norm(Zp(1:13) - Zc(1:13), inf);
            else
                rec.status = 'polish-failed';
            end
        end
        info(j) = rec;
        if opts.Verbose
            fprintf('col %4d | %-10s | %-5s %-6s | apex %d/%d | theta/T=%.4f | res %.1e -> %.1e\n', ...
                j, rec.status, rec.regime, rec.abbr, rec.chosen, rec.n_apex, ...
                rec.theta/Z(22), rec.residual_before, rec.residual_after);
        end
    end
end

%% Configuration Helpers
function opts = RegulationSettings(user)
    opts = struct( ...
        'Rule', 'option2', ...
        'TargetPhaseBL', [], ...
        'IncludeHeightMinima', false, ...
        'TieTolerance', 1e-8, ...
        'TransversalityTol', 1e-2, ...
        'EventGapTol', 1e-4, ...
        'Polish', true, ...
        'PolishTolerance', 1e-12, ...
        'AcceptResidual', 1e-9, ...
        'MaxNewtonIterations', 8, ...
        'Verbose', false);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('PoincareSectionRegulation:UnknownOption', ...
                'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    opts.Rule = lower(char(opts.Rule));
    if ~any(strcmp(opts.Rule, {'option2','highest','target'}))
        error('PoincareSectionRegulation:UnknownRule', ...
            'Rule must be ''option2'', ''highest'' or ''target''.');
    end
    if strcmp(opts.Rule, 'target') && isempty(opts.TargetPhaseBL)
        error('PoincareSectionRegulation:MissingTarget', ...
            'Rule ''target'' needs TargetPhaseBL.');
    end
end

function rec = EmptyInfo(opts)
    rec = struct('status', '', 'rule', opts.Rule, 'regime', '', 'abbr', '', ...
        'n_apex', 0, 'chosen', 0, 'shifted', false, 'theta', 0, ...
        'R1', false, 'R2', false, 'regular', false, 'ddy', NaN, ...
        'event_gap', NaN, 'n_stance', NaN, 'residual_before', NaN, ...
        'residual_candidate', NaN, 'residual_after', NaN, 'polish_drift', 0, ...
        'apex', struct());
end

function target = TargetFor(opts, j)
    target = [];
    if strcmp(opts.Rule, 'target')
        target = opts.TargetPhaseBL(min(j, numel(opts.TargetPhaseBL)));
    end
end

%% Apex Selection Helpers
function [regime, abbr] = Regime(Z)
%   The apex rule keeps the criterion of the original Gait_Identification
%   (BD2 = its abbreviation contained '2'), so the canonical apex of every
%   stored orbit stays where it was: an orbit is BD2-type when it is not
%   symmetrical by the original test and the mid-stances of its hind and
%   fore pairs are 0.3-0.7 of a stride apart. Both tests are copied below
%   unchanged from the original classifier; any error there means 'other',
%   as before. ABBR is the current gait label (Gait_Identification).
    regime = 'other'; abbr = '?';
    try
        [~, abbr] = Gait_Identification(Z(:));
        abbr = char(abbr);
    catch
        % keep '?'
    end
    try
        if ~LegacySymmetric(Z)
            d = LegacyMidstanceDiff(Z);
            if d > 0.3 && d < 0.70
                regime = 'BD2';
            end
        end
    catch
    end
end

function symmetric = LegacySymmetric(X)
    threshold = 1e-6;
    symmetric = abs(abs(X(14)-X(18))/X(22) - 0.5)<threshold && abs(abs(X(15)-X(19))/X(22) - 0.5)<threshold ...
        && abs(abs(X(16)-X(20))/X(22) - 0.5)<threshold && abs(abs(X(17)-X(21))/X(22) - 0.5)<threshold;
end

function MidstanceDiff = LegacyMidstanceDiff(X)
    % calculate mid stance of left hind
    if X(14)<X(15)
        lh_ms = (X(14)+X(15))/2/X(22);
    elseif X(14)>X(15)
        lh_ms = (X(14)+X(15)+X(22))/2/X(22);
    end
    % calculate mid stance of right hind
    if X(18)<X(19)
        rh_ms = (X(18)+X(19))/2/X(22);
    elseif X(18)>X(19)
        rh_ms = (X(18)+X(19)+X(22))/2/X(22);
    end
    % calculate midstance of hind leg pair
    if norm(lh_ms-rh_ms)<0.5
        hms = (lh_ms+rh_ms)/2;
    else
        hms = (lh_ms + rh_ms + 1)/2;
    end
    if hms>1
        hms = hms-1;
    end
    % calculate mid stance of left front
    if X(16)<X(17)
        lf_ms = (X(16)+X(17))/2/X(22);
    elseif X(16)>X(17)
        lf_ms = (X(16)+X(17)+X(22))/2/X(22);
    end
    % calculate mid stance of right front
    if X(20)<X(21)
        rf_ms = (X(20)+X(21))/2/X(22);
    elseif X(20)>X(21)
        rf_ms = (X(20)+X(21)+X(22))/2/X(22);
    end
    % calculate midstance of fore leg pair
    if norm(lf_ms-rf_ms)<0.5
        fms = (lf_ms+rf_ms)/2;
    else
        fms = (lf_ms+rf_ms+1)/2;
    end
    if fms>1
        fms = fms-1;
    end
    MidstanceDiff = norm(fms-hms);
end

function k = SelectApex(apex, regime, opts, target)
    switch opts.Rule
        case 'target'
            d = abs(mod([apex.phase_to_BL_TD] - target + 0.5, 1) - 0.5);
            candidates = find([apex.regular]);
            if isempty(candidates), candidates = 1:numel(apex); end
            [~, i] = min(d(candidates));
            k = candidates(i);
            return;
        case 'highest'
            key = [apex.y];
        otherwise % option2
            if strcmp(regime, 'BD2')
                key = [apex.dphi];
            else
                key = [apex.y];
            end
    end
    tied = find(key >= max(key) - opts.TieTolerance);
    [~, i] = min([apex(tied).phase_to_BL_TD]);
    k = tied(i);
end

function tbl = ApexTable(apex)
    tbl = struct('t', [apex.t], 'y', [apex.y], 'dphi', [apex.dphi], ...
        'ddy', [apex.ddy], 'phase_to_BL_TD', [apex.phase_to_BL_TD], ...
        'n_stance', [apex.n_stance], 'event_gap', [apex.event_gap], ...
        'regular', [apex.regular], 'is_start', [apex.is_start]);
end

%% Newton Polish Helpers
function r = Residual(z, Para)
    r = Quadrupedal_ZeroFun_v2(z(:).', Para(:).', 'skipSolve');
    r = r(:);
end

function [z, rn, J] = PolishSolution(z, Para, J, opts)
    r = Residual(z, Para); rn = norm(r, inf);
    fresh = false;
    for it = 1:opts.MaxNewtonIterations
        if rn <= opts.PolishTolerance, break; end
        if isempty(J) || size(J,1) ~= numel(r)
            J = FiniteDifferenceJacobian(z, r, Para); fresh = true;
        end
        [zt, rt] = NewtonStep(z, r, J, Para);
        if ~(norm(rt, inf) < 0.5*rn)
            if fresh, break; end
            J = FiniteDifferenceJacobian(z, r, Para); fresh = true;
            [zt, rt] = NewtonStep(z, r, J, Para);
            if ~(norm(rt, inf) < rn), break; end
        end
        z = zt; r = rt; rn = norm(r, inf);
        fresh = false;
    end
end

function [zt, rt] = NewtonStep(z, r, J, Para)
    % Minimum-norm step; singular values below 1e-8*max are dropped so the
    % one-parameter family direction is not followed.
    [U, S, V] = svd(J, 'econ');
    s = diag(S); keep = s > 1e-8*s(1);
    dz = -V(:,keep) * ((U(:,keep).' * r) ./ s(keep));
    zt = z + dz;
    rt = Residual(zt, Para);
end

function J = FiniteDifferenceJacobian(z, r, Para)
    n = numel(z); J = zeros(numel(r), n);
    for i = 1:n
        h = 1e-7*max(1, abs(z(i)));
        zp = z; zp(i) = zp(i) + h;
        J(:,i) = (Residual(zp, Para) - r)/h;
    end
end
