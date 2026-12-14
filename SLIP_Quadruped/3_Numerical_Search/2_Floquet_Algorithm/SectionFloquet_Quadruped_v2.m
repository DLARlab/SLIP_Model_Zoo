function [M, lambda, V, info] = SectionFloquet_Quadruped_v2(Z, Para, sec, fdmOPTS)
%SECTIONFLOQUET_QUADRUPED_V2 Floquet matrix at an apex, touchdown or liftoff.
%   [M, LAMBDA, V, INFO] = SectionFloquet_Quadruped_v2(Z, Para, SEC) takes a
%   22-entry orbit stored at SEC = PoincareSection(...) and differentiates
%   its full-stride return map. Apex sections use
%   FiniteDifferenceMethod_Quadruped_v2 directly.
%
%   For an event section the state is stored just before the resets at
%   time zero. The 12 coordinates omit the section leg's angle, which is
%   reconstructed from foot height on the signed acos branch of the base
%   angle. A singular angle or a lift outside the real domain rejects the
%   derivative. Columns for stance rates and rates reset at the section
%   are set to zero. Central differences of SectionReturnMap_Quadruped_v2
%   give the 12x12 derivative,
%   which is restricted to its leading 8 left singular vectors by default.
%   V contains the eigenvectors in the 12 section coordinates.
%
%   FDMOPTS accepts the same options as FiniteDifferenceMethod_Quadruped_v2.
%   For an event section TransversalityTol and EventGapTol default to the
%   values in SEC. INFO has the finite-difference diagnostics and also the
%   section label and signed crossing rate. M, LAMBDA and V are empty when
%   INFO.reasons lists a failed acceptance check.

    if nargin < 3, sec = PoincareSection(); else, sec = PoincareSection(sec); end
    if nargin < 4 || isempty(fdmOPTS), fdmOPTS = struct(); end
    if strcmp(sec.Type, 'apex')
        [M, lambda, V, info] = FiniteDifferenceMethod_Quadruped_v2(Z, Para, fdmOPTS);
        return;
    end

    opts = FDMSettings(fdmOPTS, sec);
    sec.TransversalityTol = opts.TransversalityTol;
    sec.EventGapTol = opts.EventGapTol;
    sec = PoincareSection(sec);
    Z = Z(:); Para = Para(:);
    M = []; lambda = []; V = [];
    info = struct('accepted', false, 'status', 'rejected', 'reasons', {{}}, ...
        'M12', [], 'singular_values', [], 'rank_gap', NaN, ...
        'stance', false(1,4), 'n_stance', 0, 'perturbed_index', [], 'steps', [], ...
        'base', struct(), 'convergence', NaN, 'forward_backward', NaN, ...
        'section', sec.Label, 'rate', NaN);

    %% Base orbit and section regularity
    if numel(Z) ~= 22 || numel(Para) ~= 7
        error('SectionFloquet_Quadruped_v2:InvalidInput', ...
            'Z must have 22 entries [X;E] and Para 7 entries.');
    end
    X = Z(1:13); E0 = Z(14:22); Tp = E0(9);
    if E0(sec.EventIndex) ~= 0
        info.reasons{end+1} = 'The section event time must be exactly zero.';
        return;
    end
    if ~(isfinite(Tp) && Tp > 0)
        info.reasons{end+1} = 'The stride period must be finite and positive.';
        return;
    end
    try
        crossing = SectionCrossings(Z, Para, sec);
    catch ME
        info.reasons{end+1} = ['Base crossing failed: ' ME.message];
        return;
    end
    info.stance = crossing.contact;
    info.n_stance = crossing.n_stance;
    info.rate = crossing.rate;
    if ~crossing.R2
        info.reasons{end+1} = sprintf('Start %s %.1e*T from another event (R2).', ...
            sec.Label, crossing.event_gap);
        return;
    end
    mapBase = struct('ReturnTimingJacobian', true, 'TimingTolerance', opts.TimingTolerance, ...
        'TimingAcceptTolerance', opts.TimingAcceptTolerance, 'TransversalityTol', opts.TransversalityTol);
    [qBase, base] = SectionReturnMap_Quadruped_v2(X, E0, Para, sec, mapBase);
    info.base = base;
    if ~base.accepted
        info.reasons = cellfun(@(r) ['Base map: ' r], base.reasons, 'UniformOutput', false);
        return;
    end
    if norm(base.closure, inf) > opts.PeriodicResidualTolerance
        info.reasons{end+1} = sprintf('Base orbit not periodic: |P(X)-X| = %.1e.', norm(base.closure, inf));
        return;
    end

    %% Perturbed coordinates and steps
    coordinate = setdiff(1:13, sec.EliminatedState);
    q = X(coordinate);
    rateIndex = [7 9 11 13];                         % X-index of dalpha BL FL BR FR
    zeroRate = info.stance | crossing.tied(1:2:8);
    zeroRate(sec.LegIndex) = true;
    perturbed = find(~ismember(coordinate, rateIndex(zeroRate)));
    info.perturbed_index = perturbed;
    n = numel(perturbed);
    levels = sort(opts.PerturbationMagnitude*opts.PerturbationFactors(:).', 'descend');
    scale = max(abs(q(perturbed)), opts.StateScale(perturbed));
    steps = max(scale*levels, opts.MinimumStep);
    info.steps = steps;
    clusterOf = EventClusters(base.event_times, base.E(9), opts.ClusterTolerance);
    theta = X(4) + X(sec.EliminatedState);
    if theta == 0 || abs(theta) >= pi
        info.reasons{end+1} = 'The section leg angle is outside a regular signed acos branch.';
        return;
    end
    angleSign = sign(theta);
    hipOffset = (mod(sec.LegIndex, 2) == 0) - Para(6);

    %% Perturbed maps
    mapOpts = struct('TimingJacobian', base.timing_jacobian, 'TimingTolerance', opts.TimingTolerance, ...
        'TimingAcceptTolerance', opts.TimingAcceptTolerance, 'TransversalityTol', opts.TransversalityTol);
    plus = NaN(12, n, numel(levels)); minus = plus;
    for l = 1:numel(levels)
        for j = 1:n
            for sgn = [1 -1]
                [Xp, lifted] = Perturb(X, coordinate(perturbed(j)), sgn*steps(j,l), ...
                    sec.EliminatedState, Para(4), hipOffset, angleSign);
                if ~lifted
                    info.reasons{end+1} = sprintf('Section lift failed (level %d, coordinate %d, sign %+d).', ...
                        l, perturbed(j), sgn);
                    return;
                end
                [qp, mi] = SectionReturnMap_Quadruped_v2(Xp, base.E, Para, sec, mapOpts);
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
    M12 = zeros(12); M12(:,perturbed) = fine;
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

    Ur = U(:,1:r);
    M = Ur.' * M12 * Ur;
    [W, D] = eig(M);
    lambda = diag(D);
    V = Ur * W;
    info.accepted = true;
    info.status = 'accepted';
end

%% Configuration Helpers
function opts = FDMSettings(user, sec)
    opts = struct('PerturbationMagnitude', 1e-6, 'PerturbationFactors', [4 2 1], ...
        'StateScale', ones(12,1), 'MinimumStep', 100*eps, ...
        'PeriodicResidualTolerance', 1e-7, 'TimingTolerance', 1e-13, 'TimingAcceptTolerance', 1e-10, ...
        'TransversalityTol', sec.TransversalityTol, 'EventGapTol', sec.EventGapTol, ...
        'ClusterTolerance', 1e-7, 'ConvergenceTolerance', 5e-3, 'ForwardBackwardTolerance', 5e-3, ...
        'StructuralRank', 8, 'RankGapTolerance', 1e-3);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('SectionFloquet_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    if isscalar(opts.StateScale), opts.StateScale = opts.StateScale*ones(12,1); end
    opts.StateScale = opts.StateScale(:);
    if numel(opts.PerturbationFactors) < 2
        error('SectionFloquet_Quadruped_v2:Levels', 'At least two step levels are needed.');
    end
end

%% Perturbation Helpers
function [Xp, ok] = Perturb(X, xi, h, angleIndex, legLength, hipOffset, angleSign)
    Xp = X; Xp(xi) = Xp(xi) + h;
    hip = Xp(2) + hipOffset*sin(Xp(4));
    ratio = hip/legLength;
    ok = isfinite(ratio) && abs(ratio) <= 1;
    if ok
        Xp(angleIndex) = angleSign*acos(ratio) - Xp(4);
    end
end

%% Event Order Helpers
function clusterOf = EventClusters(times, Tp, tol)
    [s, order] = sort(times(:).');
    id = cumsum([1, diff(s) > tol*Tp]);
    clusterOf = zeros(1,8); clusterOf(order) = id;
end

function ok = SameTopology(times, clusterOf)
    % Order may change only inside a cluster of (nearly) simultaneous events.
    [~, order] = sort(times(:).');
    ok = all(diff(clusterOf(order)) >= 0);
end
