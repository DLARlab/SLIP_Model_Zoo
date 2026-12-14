function [results, info] = PoincareSectionShift(results, sec, opts)
%POINCARESECTIONSHIFT Write each periodic solution at a selected section.
%   [RESULTS, INFO] = PoincareSectionShift(RESULTS, SEC) re-anchors a 29xN
%   branch to the section label or definition SEC (see PoincareSection).
%   Apex sections use PoincareSectionRegulation. At a leg event, the state
%   is taken before the tied events and their timings are set to zero.
%   A chord Newton polish then keeps these timings fixed.
%
%   PoincareSectionShift(RESULTS, SEC, OPTS) overrides the defaults:
%       Polish              true
%       AcceptResidual      1e-9
%       ResidualGrowth      10     event shifts only
%       PolishTolerance     1e-12
%       MaxNewtonIterations 8
%       Verbose             false
%   An event shift is accepted at or below max(AcceptResidual,
%   ResidualGrowth*residual_before). A stored zero event time identifies an
%   event-anchored source when measuring residual_before. If that residual
%   is unavailable, the limit is AcceptResidual.
%
%   INFO(j) gives the status, section, time shift, regularity, residuals
%   and polish drift. Event statuses are 'canonical', 'shifted',
%   'polish-failed' and 'integration-failed'. A polish failure returns the
%   re-anchored candidate with the smaller residual, with all tied event
%   times at zero. An integration failure with no candidate returns NaN
%   in rows 1:22 and retains the parameters. residual_after measures the
%   returned column, and polish_drift is its state change from the
%   unpolished candidate in the inf-norm.
%
%   See also PoincareSection, SectionCrossings, PoincareSectionCheck.

    if nargin < 2, sec = PoincareSection(); else, sec = PoincareSection(sec); end
    if nargin < 3 || isempty(opts), opts = struct(); end
    opts = ShiftSettings(opts);
    if ~isnumeric(results) || ~isreal(results) || ~ismatrix(results) || size(results,1) ~= 29
        error('PoincareSectionShift:InvalidResults', 'results must be a real numeric 29-by-N branch.');
    end

    if strcmp(sec.Type, 'apex')
        regOPTS = rmfield(opts, 'ResidualGrowth');
        regOPTS.Rule = sec.Rule;
        regOPTS.TransversalityTol = sec.TransversalityTol;
        regOPTS.EventGapTol = sec.EventGapTol;
        if strcmp(sec.Rule, 'target')
            regOPTS.TargetPhaseBL = sec.TargetPhaseBL;
        end
        [results, info] = PoincareSectionRegulation(results, regOPTS);
        if isempty(info)
            info(1).section = sec.Label;
            info = info(:, []);
        else
            [info.section] = deal(sec.Label);
        end
        return;
    end

    if ~isfloat(results), results = double(results); end  % Allow NaN columns on integration failure.
    N = size(results,2);
    template = EmptyInfo(sec);
    info = repmat(template, 1, N);
    J = [];
    previousFree = [];
    for j = 1:N
        Z = results(1:22,j);
        Para = results(23:29,j);
        rec = template;
        try
            [cross, stride] = SectionCrossings(Z, Para, sec);
        catch ME
            rec.status = 'integration-failed';
            results(1:22,j) = NaN;
            info(j) = rec;
            if opts.Verbose
                fprintf('col %4d | %s | %s\n', j, rec.status, ME.message);
            end
            continue;
        end
        r = stride.residual;
        if any(Z(14:21) == 0), r(9) = []; end
        rec.residual_before = ResidualNorm(r);
        rec.theta = cross.t;
        rec.rate = cross.rate;
        rec.R1 = cross.R1;
        rec.R2 = cross.R2;
        rec.regular = cross.regular;
        rec.event_gap = cross.event_gap;
        rec.reset_gap = cross.reset_gap;
        rec.tied = cross.tied;
        fixed = 13 + find(cross.tied);
        if all(Z(fixed) == 0)
            rec.status = 'canonical';
            rec.residual_candidate = rec.residual_before;
            rec.residual_after = rec.residual_before;
            rec.polish_drift = 0;
        else
            Zc = EventTimingRegulation(cross.Z);
            rc = Residual(Zc, Para, sec);
            rec.residual_candidate = ResidualNorm(rc);
            best = Zc;
            rec.residual_after = rec.residual_candidate;
            if opts.Polish && isfinite(rec.residual_candidate)
                free = setdiff(1:22, fixed);
                if ~isequal(free, previousFree), J = []; end
                try
                    [Zp, rp, J] = PolishSolution(Zc, rc, Para, sec, free, J, opts);
                    if rp < rec.residual_after
                        best = Zp;
                        rec.residual_after = rp;
                    end
                catch ME
                    J = [];
                    if opts.Verbose
                        fprintf('col %4d | polish trial failed | %s\n', j, ME.message);
                    end
                end
                previousFree = free;
            end
            best = EventTimingRegulation(best);
            best(fixed) = 0;
            results(1:22,j) = best;
            rec.polish_drift = norm(best(1:13) - Zc(1:13), inf);

            limit = opts.AcceptResidual;
            if isfinite(rec.residual_before)
                limit = max(limit, opts.ResidualGrowth*rec.residual_before);
            end
            rec.status = 'polish-failed';
            if isfinite(rec.residual_after) && rec.residual_after <= limit
                rec.status = 'shifted';
            end
        end
        info(j) = rec;
        if opts.Verbose
            fprintf('col %4d | %-18s | %s | theta/T=%.4f | res %.1e -> %.1e\n', ...
                j, rec.status, rec.section, rec.theta/Z(22), ...
                rec.residual_before, rec.residual_after);
        end
    end
end

%% Configuration Helpers
function opts = ShiftSettings(user)
    opts = struct('Polish', true, 'AcceptResidual', 1e-9, 'ResidualGrowth', 10, ...
        'PolishTolerance', 1e-12, 'MaxNewtonIterations', 8, 'Verbose', false);
    if ~isstruct(user) || ~isscalar(user)
        error('PoincareSectionShift:InvalidOptions', 'opts must be a scalar struct.');
    end
    names = fieldnames(user);
    for i = 1:numel(names)
        name = names{i};
        if ~isfield(opts, name)
            error('PoincareSectionShift:UnknownOption', 'Unknown option ''%s''.', name);
        end
        opts.(name) = user.(name);
    end
    validateattributes(opts.Polish, {'logical', 'numeric'}, {'scalar', 'binary'}, mfilename, 'opts.Polish');
    validateattributes(opts.Verbose, {'logical', 'numeric'}, {'scalar', 'binary'}, mfilename, 'opts.Verbose');
    limits = {'AcceptResidual', 'ResidualGrowth', 'PolishTolerance', 'MaxNewtonIterations'};
    for i = 1:numel(limits)
        name = limits{i};
        validateattributes(opts.(name), {'numeric'}, {'real', 'finite', 'scalar', 'nonnegative'}, ...
            mfilename, ['opts.' name]);
    end
    validateattributes(opts.MaxNewtonIterations, {'numeric'}, {'integer'}, mfilename, 'opts.MaxNewtonIterations');
end

function rec = EmptyInfo(sec)
    rec = struct('status', '', 'section', sec.Label, 'theta', NaN, 'rate', NaN, ...
        'R1', false, 'R2', false, 'regular', false, 'event_gap', NaN, ...
        'reset_gap', NaN, 'tied', false(1,8), 'residual_before', NaN, ...
        'residual_candidate', NaN, 'residual_after', NaN, 'polish_drift', NaN);
end

%% Newton Polish Helpers
function r = Residual(z, Para, sec)
    r = [];
    if any(~isfinite(z)) || z(22) <= 0, return; end
    try
        r = PoincareSectionResidual(z, Para, sec);
    catch
        % An unusable trial is rejected by ResidualNorm.
    end
end

function rn = ResidualNorm(r)
    rn = Inf;
    if ~isempty(r) && isreal(r) && all(isfinite(r(:)))
        rn = norm(r, inf);
    end
end

function [z, rn, J] = PolishSolution(z, r, Para, sec, free, J, opts)
    rn = ResidualNorm(r);
    for it = 1:opts.MaxNewtonIterations
        if rn <= opts.PolishTolerance, break; end
        fresh = isempty(J) || size(J,1) ~= numel(r);
        if fresh
            J = FiniteDifferenceJacobian(z, r, Para, sec, free);
        end
        if isempty(J), break; end
        [zt, rt] = NewtonStep(z, r, J, Para, sec, free);
        trialNorm = ResidualNorm(rt);
        if ~(trialNorm < 0.5*rn)
            if fresh, break; end
            J = FiniteDifferenceJacobian(z, r, Para, sec, free);
            if isempty(J), break; end
            [zt, rt] = NewtonStep(z, r, J, Para, sec, free);
            trialNorm = ResidualNorm(rt);
            if ~(trialNorm < rn), break; end
        end
        z = zt;
        r = rt;
        rn = trialNorm;
    end
end

function [zt, rt] = NewtonStep(z, r, J, Para, sec, free)
    % Drop the small singular directions and keep the step minimum-norm.
    [U, S, V] = svd(J, 'econ');
    s = diag(S);
    keep = s > 1e-8*s(1);
    dz = -V(:,keep) * ((U(:,keep).' * r) ./ s(keep));
    zt = z;
    zt(free) = z(free) + dz;
    rt = Residual(zt, Para, sec);
end

function J = FiniteDifferenceJacobian(z, r, Para, sec, free)
    J = zeros(numel(r), numel(free));
    for i = 1:numel(free)
        k = free(i);
        h = 1e-7*max(1, abs(z(k)));
        zp = z;
        zp(k) = zp(k) + h;
        rp = Residual(zp, Para, sec);
        if ~isfinite(ResidualNorm(rp))
            J = [];
            return;
        end
        J(:,i) = (rp - r)/h;
    end
end
