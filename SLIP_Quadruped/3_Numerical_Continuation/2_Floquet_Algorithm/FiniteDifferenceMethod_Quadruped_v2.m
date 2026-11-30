function [M, lambda, V, info] = FiniteDifferenceMethod_Quadruped_v2(Z, Para, fdmOPTS)
%FINITEDIFFERENCEMETHOD_QUADRUPED_V2 Floquet matrix of the apex return map by finite differences.
%   [M, LAMBDA, V, INFO] = FiniteDifferenceMethod_Quadruped_v2(Z, Para) takes
%   one periodic solution Z = results(1:22,i) whose start is a regular apex
%   and Para = results(23:29,i). It differentiates the full-stride return
%   map P to the local apex section (PoincareMap_Quadruped_v2) in the 12
%   section coordinates q = X([1 2 4:13]) by scaled central differences,
%       M12(:,j) = (P(q + h_j e_j) - P(q - h_j e_j)) / (2 h_j),
%   re-solving all nine timing equations for every perturbed map.
%
%   Structural rank. Each leg touches down once per stride: its angle is
%   then fixed by ground contact and its rate is reset, so a swing leg's
%   (alpha, dalpha) reach the return only through its touchdown time, and a
%   stance leg's dalpha is reset at liftoff. Hence rank(M12) = 12 - 4 = 8 at
%   every apex. The image of P is invariant, so the Floquet matrix is
%   returned restricted to it:
%       M = U' * M12 * U   (8x8),  U = leading 8 left singular vectors,
%   whose eigenvalues LAMBDA are the 8 physical multipliers (the 4
%   structural zeros are removed). V = U * eigenvectors (12x8, section
%   coordinates). Stance-leg rate columns of M12 are exactly zero and are
%   not computed.
%
%   M = [] when the base orbit, a perturbed map, the event order,
%   convergence over the step levels, forward/backward agreement or the
%   rank gap fails.
%
%   FiniteDifferenceMethod_Quadruped_v2(Z, Para, FDMOPTS) overrides:
%       PerturbationMagnitude     1e-6
%       PerturbationFactors       [4 2 1]    step levels, coarse to fine
%       StateScale                ones(12,1) step_j = level*max(|q_j|, scale_j)
%       PeriodicResidualTolerance 1e-7
%       TimingTolerance           1e-13      Newton target for the nine timing equations
%       TimingAcceptTolerance     1e-10      a perturbed map is accepted below this
%       TransversalityTol         1e-2
%       EventGapTol               1e-4       fraction of T
%       ClusterTolerance          1e-7       events closer than this*T form a cluster
%       ConvergenceTolerance      5e-3
%       ForwardBackwardTolerance  5e-3
%       StructuralRank            8
%       RankGapTolerance          1e-3       sigma(r+1)/sigma(r) must be below
%   INFO fields: accepted, status, reasons, M12, singular_values, rank_gap,
%   stance (1x4), perturbed_index, steps, base (map info), convergence,
%   forward_backward.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, sections 1.4 and 4.6.

    if nargin < 3 || isempty(fdmOPTS), fdmOPTS = struct(); end
    opts = FDMSettings(fdmOPTS);
    Z = Z(:); Para = Para(:);
    X = Z(1:13); E0 = EventTimingRegulation(Z(14:22)); Tp = E0(9);
    M = []; lambda = []; V = [];
    info = struct('accepted', false, 'status', 'rejected', 'reasons', {{}}, ...
        'M12', [], 'singular_values', [], 'rank_gap', NaN, ...
        'stance', false(1,4), 'n_stance', 0, 'perturbed_index', [], 'steps', [], ...
        'base', struct(), 'convergence', NaN, 'forward_backward', NaN);

    %% Base orbit and section regularity
    for L = 1:4
        info.stance(L) = InContact(0, E0(2*L-1), E0(2*L));
    end
    info.n_stance = nnz(info.stance);
    gap = min(abs(mod(E0(1:8) + 0.5*Tp, Tp) - 0.5*Tp))/Tp;
    if gap < opts.EventGapTol
        info.reasons{end+1} = sprintf('Start apex %.1e*T from an event (R2).', gap);
        return;
    end
    mapBase = struct('ReturnTimingJacobian', true, 'TimingTolerance', opts.TimingTolerance, ...
        'TimingAcceptTolerance', opts.TimingAcceptTolerance, 'TransversalityTol', opts.TransversalityTol);
    [qBase, base] = PoincareMap_Quadruped_v2(X, E0, Para, mapBase);
    info.base = base;
    if ~base.accepted
        info.reasons = [info.reasons, cellfun(@(r) ['Base map: ' r], base.reasons, 'UniformOutput', false)];
        return;
    end
    if norm(base.closure, inf) > opts.PeriodicResidualTolerance
        info.reasons{end+1} = sprintf('Base orbit not periodic: |P(X)-X| = %.1e.', norm(base.closure, inf));
        return;
    end

    %% Perturbed coordinates and steps
    q = X([1 2 4:13]);
    stanceRateIndex = [6 8 10 12];                      % q-index of dalpha BL FL BR FR
    perturbed = setdiff(1:12, stanceRateIndex(info.stance));   % stance rates: zero columns
    info.perturbed_index = perturbed;
    n = numel(perturbed);
    levels = sort(opts.PerturbationMagnitude*opts.PerturbationFactors(:).', 'descend');
    scale = max(abs(q(perturbed)), opts.StateScale(perturbed));
    steps = max(scale*levels, opts.MinimumStep);
    info.steps = steps;
    clusterOf = EventClusters(base.event_times, Tp, opts.ClusterTolerance);

    %% Perturbed maps
    mapOpts = struct('TimingJacobian', base.timing_jacobian, 'TimingTolerance', opts.TimingTolerance, ...
        'TimingAcceptTolerance', opts.TimingAcceptTolerance, 'TransversalityTol', opts.TransversalityTol);
    plus = NaN(12, n, numel(levels)); minus = plus;
    for l = 1:numel(levels)
        for j = 1:n
            for sgn = [1 -1]
                Xp = Perturb(X, perturbed(j), sgn*steps(j,l));
                [qp, mi] = PoincareMap_Quadruped_v2(Xp, base.E, Para, mapOpts);
                if ~mi.accepted
                    info.reasons{end+1} = sprintf('Map rejected (level %d, coordinate %d, sign %+d): %s', ...
                        l, perturbed(j), sgn, strjoin(mi.reasons, ' | '));
                    return;
                end
                if ~SameTopology(mi.event_times, clusterOf)
                    info.reasons{end+1} = sprintf('Event order changed (level %d, coordinate %d, sign %+d).', ...
                        l, perturbed(j), sgn);
                    return;
                end
                if sgn > 0, plus(:,j,l) = qp; else, minus(:,j,l) = qp; end
            end
        end
    end

    %% Derivatives and acceptance
    central = NaN(12, n, numel(levels));
    for l = 1:numel(levels)
        central(:,:,l) = (plus(:,:,l) - minus(:,:,l)) ./ (2*steps(:,l).');
    end
    fine = central(:,:,end); coarse = central(:,:,end-1);
    colChange = vecnorm(fine - coarse) ./ (1 + vecnorm(fine));
    info.convergence = max([norm(fine - coarse, 'fro')/(1 + norm(fine, 'fro')), colChange]);
    forward = (plus(:,:,end) - qBase) ./ steps(:,end).';
    backward = (qBase - minus(:,:,end)) ./ steps(:,end).';
    info.forward_backward = max(vecnorm(forward - backward) ./ (1 + vecnorm(fine)));
    M12 = zeros(12); M12(:, perturbed) = fine;
    info.M12 = M12;
    if ~(info.convergence <= opts.ConvergenceTolerance)
        info.reasons{end+1} = sprintf('Derivative not converged over step levels: %.1e.', info.convergence);
    end
    if ~(info.forward_backward <= opts.ForwardBackwardTolerance)
        info.reasons{end+1} = sprintf('Forward/backward derivatives disagree: %.1e.', info.forward_backward);
    end
    if any(~isfinite(M12(:)))
        info.reasons{end+1} = 'Derivative matrix is not finite.';
        return;
    end

    %% Restriction to the image of the return map
    r = opts.StructuralRank;
    [U, S, ~] = svd(M12);
    sv = diag(S); info.singular_values = sv;
    info.rank_gap = sv(r+1)/max(sv(r), realmin);
    if ~(info.rank_gap <= opts.RankGapTolerance)
        info.reasons{end+1} = sprintf('No clear rank-%d gap: sigma(%d)/sigma(%d) = %.1e.', r, r+1, r, info.rank_gap);
    end
    if ~isempty(info.reasons), return; end

    Ur = U(:, 1:r);
    M = Ur.' * M12 * Ur;
    [W, D] = eig(M);
    lambda = diag(D);
    V = Ur * W;
    info.accepted = true;
    info.status = 'accepted';
end

%% Configuration Helpers
function opts = FDMSettings(user)
    opts = struct('PerturbationMagnitude', 1e-6, 'PerturbationFactors', [4 2 1], ...
        'StateScale', ones(12,1), 'MinimumStep', 100*eps, ...
        'PeriodicResidualTolerance', 1e-7, 'TimingTolerance', 1e-13, 'TimingAcceptTolerance', 1e-10, ...
        'TransversalityTol', 1e-2, 'EventGapTol', 1e-4, 'ClusterTolerance', 1e-7, ...
        'ConvergenceTolerance', 5e-3, 'ForwardBackwardTolerance', 5e-3, ...
        'StructuralRank', 8, 'RankGapTolerance', 1e-3);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('FiniteDifferenceMethod_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    if isscalar(opts.StateScale), opts.StateScale = opts.StateScale*ones(12,1); end
    opts.StateScale = opts.StateScale(:);
    if numel(opts.PerturbationFactors) < 2
        error('FiniteDifferenceMethod_Quadruped_v2:Levels', 'At least two step levels are needed.');
    end
end

%% Perturbation Helpers
function Xp = Perturb(X, qi, h)
    % q index -> X index (q = X([1 2 4:13])); dy = X(3) is never perturbed.
    xi = qi + (qi >= 3);
    Xp = X; Xp(xi) = Xp(xi) + h;
end

%% Event Order Helpers
function clusterOf = EventClusters(times, Tp, tol)
    [s, order] = sort(times(:).');
    id = cumsum([1, diff(s) > tol*Tp]);
    clusterOf = zeros(1, 8); clusterOf(order) = id;
end

function ok = SameTopology(times, clusterOf)
    % Order may change only inside a cluster of (nearly) simultaneous events.
    [~, order] = sort(times(:).');
    ok = all(diff(clusterOf(order)) >= 0);
end

function c = InContact(t, td, lo)
    if td < lo, c = t > td && t < lo; else, c = t < lo || t > td; end
end
