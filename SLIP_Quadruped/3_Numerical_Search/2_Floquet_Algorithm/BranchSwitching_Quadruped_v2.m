function [X1, X2, Para, info] = BranchSwitching_Quadruped_v2(Z_c, Para, bifurcation, Radius, numOPTS, switchOptions)
%BRANCHSWITCHING_QUADRUPED_V2 Seed pairs on the branches through a critical orbit.
%   [X1, X2, PARA, INFO] = BranchSwitching_Quadruped_v2(Z_C, PARA,
%   BIFURCATION, RADIUS, NUMOPTS, SWITCHOPTIONS) starts from the refined
%   critical orbit Z_C (CriticalOrbitRefinement_Quadruped_v2) of a '+1'
%   detection and returns, for every branch leaving Z_C other than the
%   parent, two corrected periodic solutions on it: X1(:,r) at distance
%   RADIUS and X2(:,r) at 2*RADIUS from Z_C (section coordinates). Each
%   pair continues its branch with
%       NumericalContinuation1D_Quadruped_v2(X1(:,r), X2(:,r), PARA, ...
%           Radius, numOPTS, struct('PreserveSeedOrder', true, 'DirectionCount', 1))
%
%   Method. On the apex section, with q = X([1 2 4:13]):
%   1. Floquet matrix M (8x8, image of the return map) at Z_C. The kernel
%      of M - I (singular values below KernelTolerance) holds the parent
%      tangent and the critical directions; the parent tangent (from the
%      bracket columns) is projected out, leaving the critical space C.
%   2. Trial directions u: first the symmetry-adapted directions of C
%      (SymmetrySplit, below), then trials in each subspace of C fixed by
%      one leg-pair swap (SwapPlaneTrials), then directions spread over the
%      unit sphere of C (both signs of every axis plus TrialCount points:
%      equally spaced angles for a 2-D space, a Fibonacci sphere for 3-D).
%      Each trial is lifted to a full solution:
%      dX from u with dy = 0,
%      dE = response of the nine event times (PoincareMap_Quadruped_v2).
%   3. Each trial is corrected with the periodic residual plus the
%      hyperplane u'(q - q_c) = RADIUS. Near Z_C this hyperplane meets every
%      branch whose tangent has a component along u, the parent only far
%      away (its tangent is orthogonal to u), so the corrector lands on a
%      daughter branch. Results on the parent are discarded.
%   4. Results are grouped by their realised direction in C (one group per
%      oriented branch) and each group gets a second point at 2*RADIUS on
%      its realised direction.
%   Symmetry split. The model is unchanged when the two hind legs swap
%   (sB: BL <-> BR) or the two fore legs swap (sF: FL <-> FR); for a
%   hind/fore symmetric body (lb = 0.5, krl = 1, osa = 0) also under the
%   mirror x -> -x (M: hind <-> fore, angles, dx, phi, dphi negated). C is
%   projected on the joint eigenspaces of sB and sF (and of M when the
%   critical orbit is its own mirror, e.g. a gait in place); each nonzero
%   projection gives trial directions (both signs) before the sphere, so a
%   daughter that keeps a symmetry of the parent is tried along its own
%   fixed subspace (equivariant branching) rather than by chance.
%   Swap-plane trials. At a critical orbit fixed by a leg-pair swap, the
%   corrector preserves that swap's fixed subspace for a trial in it.
%   Sampling it helps find daughters that keep only one swap, such as
%   half-bounds.
%
%   '-1' (period doubling, needs a two-stride orbit) and 'complex' (needs
%   an invariant circle) are not same-stride branch points: no seeds are
%   returned and INFO.status says so.
%
%   SWITCHOPTIONS fields:
%       ParentBranch      29xN branch holding the bracket columns (required)
%       FDMOptions        struct for FiniteDifferenceMethod_Quadruped_v2
%       KernelTolerance   1e-3   singular values of M - I counted as zero
%       ParentTolerance   0.25   a result is on the parent if its orbit
%                                signature distance to the parent is below
%                                this fraction of its distance to Z_C
%       ClusterCosine     0.95   same branch if realised directions agree
%       TrialCount        60     points on the sphere besides the axes
%       SymmetrySplit     true   symmetry-adapted trial directions first
%       SwapPlaneTrials   0      extra points besides the axes in each
%                                single-swap fixed subspace of dimension
%                                at least two (0 disables these trials)
%                                independent of SymmetrySplit
%       DropMirrorRays    true   at a critical orbit that is its own mirror,
%                                keep one ray of each mirror pair (the one
%                                moving forward); INFO.mirror_pairs_dropped
%       AdmissibilityPreset, AllowTension, AllowNegativeSpeed, RequireRetraction
%                                contact rules (ContinuationAdmissibilitySettings);
%                                each ray gets the verdicts of its two points
%                                (rays are kept either way; the continuation
%                                of a ray applies the rules)
%       Verbose           false
%   INFO fields: status, type, kernel (singular values, dimension, C),
%   trials (table), rays (struct array: direction, q_direction, gait,
%   residuals, parent_distance, symmetry, admissibility, accepted), n_rays,
%   symmetry (the components of C found by the split).

    if nargin < 5 || isempty(numOPTS)
        numOPTS = optimset('Algorithm','levenberg-marquardt','Display','off', ...
            'TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
    end
    if nargin < 6 || isempty(switchOptions), switchOptions = struct(); end
    opts = SwitchSettings(switchOptions);
    Z_c = EventTimingRegulation(Z_c(:)); Para = Para(:);
    X1 = zeros(22,0); X2 = zeros(22,0);
    info = struct('status', '', 'type', bifurcation.type, 'kernel', struct(), ...
        'trials', table(), 'rays', struct([]), 'n_rays', 0);

    if ~strcmp(bifurcation.type, '+1')
        info.status = sprintf(['unsupported: a ''%s'' crossing is not a same-stride branch point ' ...
            '(period doubling needs a two-stride orbit, a complex pair an invariant circle)'], bifurcation.type);
        return;
    end
    if isempty(opts.ParentBranch)
        error('BranchSwitching_Quadruped_v2:MissingParent', 'switchOptions.ParentBranch (29xN) is required.');
    end

    %% 1. Critical space
    [~, ~, ~, fdm] = FiniteDifferenceMethod_Quadruped_v2(Z_c, Para, opts.FDMOptions);
    if isempty(fdm.M12)
        info.status = ['FDM rejected at the critical orbit: ' strjoin(fdm.reasons, ' ')];
        return;
    end
    [U, ~, ~] = svd(fdm.M12);
    Ur = U(:,1:8);
    M = Ur.' * fdm.M12 * Ur;
    [~, S, W] = svd(M - eye(8));
    sigma = diag(S);
    kernel = W(:, sigma <= opts.KernelTolerance);
    tangent = ParentTangent(opts.ParentBranch, bifurcation.columns, Para);
    t = Ur.' * tangent; t = t / norm(t);
    info.kernel = struct('singular_values', sigma.', 'dimension', size(kernel,2), ...
        'tangent_in_kernel', norm(kernel.'*t), 'C', []);
    if size(kernel,2) < 2
        info.status = sprintf(['no critical direction: dim ker(M - I) = %d at tolerance %.1e ' ...
            '(smallest singular values %s)'], size(kernel,2), opts.KernelTolerance, mat2str(sigma(end-2:end).', 3));
        return;
    end
    [Pc, Sc] = svd(kernel - t*(t.'*kernel), 'econ');
    C = Pc(:, 1:size(kernel,2) - 1);                 % critical space, orthonormal, tangent removed
    info.kernel.C = C;
    info.kernel.removed_singular_value = Sc(end);
    c = size(C, 2);

    %% 2-3. Trial directions, lifted and corrected
    Q = Ur * C;                                      % 12 x c, section coordinates
    q_c = Z_c([1 2 4:13]);
    trials = zeros(c, 0); trialLabels = {};
    info.symmetry = struct('label', {}, 'dimension', {});
    if opts.SymmetrySplit
        [trials, trialLabels, info.symmetry] = SymmetryTrials(Q, q_c, Para);
    end
    if opts.SwapPlaneTrials > 0
        [planeTrials, planeLabels] = SwapPlaneDirections(Q, opts.SwapPlaneTrials);
        trials = [trials, planeTrials];
        trialLabels = [trialLabels, planeLabels];
    end
    sphereTrials = TrialDirections(c, opts.TrialCount);
    trials = [trials, sphereTrials];
    trialLabels = [trialLabels, repmat({''}, 1, size(sphereTrials, 2))];
    sigParent = ParentSignatures(opts.ParentBranch, bifurcation.columns);
    sigC = OrbitSignature([Z_c; Para]);
    rows = cell(0, 9);
    accepted = zeros(22,0); realised = zeros(c,0); accepted_trial = zeros(1,0);
    for i = 1:size(trials,2)
        u = Q * trials(:,i); u = u / norm(u);
        [Z, residual, ok, why] = CorrectOnRay(Z_c, Para, u, Radius, numOPTS);
        dParent = NaN; dCentre = NaN; direction = NaN(c,1);
        if ok
            sig = OrbitSignature([Z; Para]);
            dCentre = norm(sig - sigC);
            dParent = PolylineDistance(sig, sigParent);
            if dParent < opts.ParentTolerance * dCentre
                ok = false; why = 'on the parent branch';
            else
                direction = C.' * (Ur.' * (Z([1 2 4:13]) - q_c));
                direction = direction / norm(direction);
                accepted(:,end+1) = Z; realised(:,end+1) = direction; %#ok<AGROW>
                accepted_trial(end+1) = i; %#ok<AGROW>
            end
        end
        rows(end+1,:) = {i, trials(:,i).', ok, why, residual, dParent, dCentre, direction.', trialLabels{i}}; %#ok<AGROW>
        if opts.Verbose
            fprintf('trial %2d/%d | %-22s | residual %.1e | parent %.2e / centre %.2e\n', ...
                i, size(trials,2), why, residual, dParent, dCentre);
        end
    end
    info.trials = cell2table(rows, 'VariableNames', ...
        {'trial', 'direction', 'accepted', 'note', 'residual', 'parent_distance', 'centre_distance', 'realised', 'symmetry'});

    %% 4. One ray per realised direction, second point at 2*Radius
    groups = Cluster(realised, opts.ClusterCosine);
    rays = struct('direction', {}, 'q_direction', {}, 'X1', {}, 'X2', {}, 'gait', {}, ...
        'residuals', {}, 'parent_distance', {}, 'members', {}, 'symmetry', {}, ...
        'admissibility', {}, 'accepted', {});
    admSettings = ContinuationAdmissibilitySettings(AdmissibilityOptions(opts));
    trialLabelOf = trialLabels(accepted_trial);
    for g = 1:numel(groups)
        members = groups{g};
        mean_dir = mean(realised(:,members), 2); mean_dir = mean_dir / norm(mean_dir);
        [~, j] = max(mean_dir.' * realised(:,members));
        Z1 = accepted(:, members(j));
        u2 = Z1([1 2 4:13]) - q_c; u2 = u2 / norm(u2);
        guess = EventTimingRegulation(Z_c + 2*Difference(Z1, Z_c));
        [Z2, res2, ok2, why2] = CorrectOnRay(Z_c, Para, u2, 2*Radius, numOPTS, guess);
        if ok2
            same = (Z2([1 2 4:13]) - q_c).' * u2 / norm(Z2([1 2 4:13]) - q_c) >= opts.ClusterCosine;
            if ~same, ok2 = false; why2 = 'second point left the ray'; end
        end
        if ~ok2
            if opts.Verbose, fprintf('ray %d dropped: %s\n', g, why2); end
            continue;
        end
        [~, abbr1] = SafeGait(Z1); [~, abbr2] = SafeGait(Z2);
        adm = ContactAdmissibility([[Z1; Para], [Z2; Para]], admSettings);
        labels = unique(trialLabelOf(members)); labels = labels(~cellfun(@isempty, labels));
        rays(end+1) = struct('direction', mean_dir, 'q_direction', u2, 'X1', Z1, 'X2', Z2, ...
            'gait', {{abbr1, abbr2}}, 'residuals', [NaN res2], ...
            'parent_distance', PolylineDistance(OrbitSignature([Z2; Para]), sigParent), ...
            'members', members, 'symmetry', {strjoin(labels, ' ')}, ...
            'admissibility', adm, 'accepted', all(adm.accepted)); %#ok<AGROW>
        X1(:,end+1) = Z1; X2(:,end+1) = Z2; %#ok<AGROW>
    end
    % A critical orbit that is its own mirror (a gait in place of a
    % hind/fore symmetric body) gives its rays in mirror pairs: keep the one
    % moving forward (MirrorOrbit; D4 of the bifurcation-tree plan).
    info.mirror_pairs_dropped = 0;
    if opts.DropMirrorRays && numel(rays) > 1 && MirrorInvariant(Z_c, Para)
        sigs = zeros(23, numel(rays)); sigsM = sigs;
        for r = 1:numel(rays)
            sigs(:,r) = OrbitSignature([rays(r).X2; Para]);
            sigsM(:,r) = OrbitSignature(MirrorOrbit([rays(r).X2; Para]));
        end
        drop = false(1, numel(rays));
        for r = 1:numel(rays)
            if drop(r), continue; end
            for q = r+1:numel(rays)
                if ~drop(q) && norm(sigsM(:,r) - sigs(:,q)) <= 1e-6 * max(1, norm(sigs(:,q)))
                    if rays(r).admissibility.meanSpeed(2) < rays(q).admissibility.meanSpeed(2)
                        drop(r) = true; break;
                    else
                        drop(q) = true;
                    end
                end
            end
        end
        rays = rays(~drop); X1 = X1(:, ~drop); X2 = X2(:, ~drop);
        info.mirror_pairs_dropped = nnz(drop);
    end
    info.rays = rays;
    info.n_rays = numel(rays);
    info.status = sprintf('%d branch(es) found (critical space dimension %d)', numel(rays), c);
end

%% Settings
function opts = SwitchSettings(user)
    opts = struct('ParentBranch', [], 'FDMOptions', struct(), 'KernelTolerance', 1e-3, ...
        'ParentTolerance', 0.25, 'ClusterCosine', 0.95, 'TrialCount', 60, 'Verbose', false, ...
        'SymmetrySplit', true, 'SwapPlaneTrials', 0, 'DropMirrorRays', true, ...
        'AdmissibilityPreset', '', 'AllowTension', [], 'AllowNegativeSpeed', [], 'RequireRetraction', []);
    names = fieldnames(user);
    for i = 1:numel(names)
        if ~isfield(opts, names{i})
            error('BranchSwitching_Quadruped_v2:UnknownOption', 'Unknown option ''%s''.', names{i});
        end
        opts.(names{i}) = user.(names{i});
    end
    validateattributes(opts.SwapPlaneTrials, {'numeric'}, ...
        {'real', 'finite', 'scalar', 'integer', 'nonnegative'}, mfilename, 'SwapPlaneTrials');
    opts.SwapPlaneTrials = double(opts.SwapPlaneTrials);
end

function a = AdmissibilityOptions(opts)
    a = struct('Preset', opts.AdmissibilityPreset);
    names = {'AllowTension', 'AllowNegativeSpeed', 'RequireRetraction'};
    for i = 1:numel(names)
        if ~isempty(opts.(names{i})), a.(names{i}) = opts.(names{i}); end
    end
end

function tf = MirrorInvariant(Z_c, Para)
    % hind/fore symmetric body and a critical orbit equal to its mirror
    tf = abs(Para(6) - 0.5) < 1e-12 && abs(Para(7) - 1) < 1e-12 && abs(Para(5)) < 1e-12;
    if ~tf, return; end
    s = OrbitSignature([Z_c(:); Para]); sm = OrbitSignature(MirrorOrbit([Z_c(:); Para]));
    tf = norm(s - sm) <= 1e-8 * max(1, norm(s));
end

%% Symmetry split
function [trials, labels, comps] = SymmetryTrials(Q, q_c, Para)
    % Trial directions (in C coordinates) along the joint eigenspaces of the
    % leg-pair swaps sB, sF and, for a mirror-invariant critical orbit of a
    % hind/fore symmetric body, the mirror M. Q: 12 x c basis of C in q.
    c = size(Q, 2);
    I = eye(12);
    [sB, sF] = LegSwapMatrices(I);
    M = I; M([5 6 7 8 9 10 11 12], :) = -I([7 8 5 6 11 12 9 10], :);
    M(1,1) = -1; M(3,3) = -1; M(4,4) = -1;                   % dx, phi, dphi
    useMirror = abs(Para(6) - 0.5) < 1e-12 && abs(Para(7) - 1) < 1e-12 && abs(Para(5)) < 1e-12 ...
        && norm(M*q_c - q_c) <= 1e-8 * max(1, norm(q_c));
    names = {'+', '-'};
    trials = zeros(c, 0); labels = {}; comps = struct('label', {}, 'dimension', {});
    for a = [1 -1]
        for b = [1 -1]
            % M exchanges the sB and sF eigenspaces: it splits a component
            % only where both signs agree
            split = useMirror && a == b;
            mirrorSigns = 1;
            if split, mirrorSigns = [1 -1]; end
            for m = mirrorSigns
                P = (I + a*sB)/2 * (I + b*sF)/2;
                if split, P = P * (I + m*M)/2; end
                A = Q.' * P * Q;                              % projection seen in C coordinates
                [V, D] = eig((A + A.')/2);
                keep = diag(D) > 0.5;                         % eigenvalue 1: inside the component
                if ~any(keep), continue; end
                label = sprintf('sB%s sF%s', names{(3-a)/2}, names{(3-b)/2});
                if split, label = sprintf('%s M%s', label, names{(3-m)/2}); end
                comps(end+1) = struct('label', label, 'dimension', nnz(keep)); %#ok<AGROW>
                for v = V(:, keep)
                    trials(:, end+1) = v; trials(:, end+1) = -v; %#ok<AGROW>
                    labels(end+1:end+2) = {label, label};
                end
            end
        end
    end
end

function [trials, labels] = SwapPlaneDirections(Q, count)
    I = eye(12);
    [sB, sF] = LegSwapMatrices(I);
    swaps = {sB, sF};
    names = {'sB+', 'sF+'};
    trials = zeros(size(Q, 2), 0); labels = {};
    for j = 1:numel(swaps)
        A = Q.' * ((I + swaps{j})/2) * Q;
        [V, D] = eig((A + A.')/2);
        V = V(:, diag(D) > 0.5);
        % A one-dimensional subspace is already covered by the symmetry split.
        if size(V, 2) < 2, continue; end
        directions = V * TrialDirections(size(V, 2), count);
        trials = [trials, directions]; %#ok<AGROW>
        labels = [labels, repmat(names(j), 1, size(directions, 2))]; %#ok<AGROW>
    end
end

function [sB, sF] = LegSwapMatrices(I)
    sB = I; sB([5 6 9 10], :) = I([9 10 5 6], :);            % BL <-> BR
    sF = I; sF([7 8 11 12], :) = I([11 12 7 8], :);          % FL <-> FR
end

%% Critical space helpers
function t = ParentTangent(R, cols, Para)
    % Parent branch tangent in section coordinates from the bracket columns
    % (both written at the same apex).
    Za = EventTimingRegulation(R(1:22,cols(1))); Zb = EventTimingRegulation(R(1:22,cols(2)));
    pa = mod(Za(14), Za(22))/Za(22); pb = mod(Zb(14), Zb(22))/Zb(22);
    if abs(mod(pa - pb + 0.5, 1) - 0.5) > 0.05
        moved = PoincareSectionRegulation([Zb; Para], struct('Rule', 'target', 'TargetPhaseBL', pa));
        Zb = moved(1:22);
    end
    t = Zb([1 2 4:13]) - Za([1 2 4:13]);
end

function U = TrialDirections(c, count)
    % Unit vectors spread over the sphere of the c-dimensional critical
    % space (both signs of every axis first). c = 2: equally spaced angles;
    % c = 3: Fibonacci sphere; c > 3: axes and pair diagonals.
    U = [eye(c), -eye(c)];
    switch c
        case 1
        case 2
            a = 2*pi*(0:count-1)/count;
            U = [U, [cos(a); sin(a)]];
        case 3
            k = (0:count-1) + 0.5;
            z = 1 - 2*k/count; r = sqrt(1 - z.^2); a = pi*(1 + sqrt(5))*k;
            U = [U, [r.*cos(a); r.*sin(a); z]];
        otherwise
            combos = nchoosek(1:c, 2);
            for i = 1:size(combos,1)
                for sgn = [1 1; 1 -1; -1 1; -1 -1].'
                    v = zeros(c,1); v(combos(i,:)) = sgn/sqrt(2);
                    U(:,end+1) = v; %#ok<AGROW>
                end
            end
    end
end

%% Correction on a ray
function [Z, residual, ok, why] = CorrectOnRay(Z_c, Para, u, h, numOPTS, guess)
    % Periodic orbit with u'(q - q_c) = h, from the lifted guess.
    ok = false; residual = NaN;
    q_c = Z_c([1 2 4:13]);
    if nargin < 6 || isempty(guess)
        guess = Lift(Z_c, Para, u, h);
        if isempty(guess)
            Z = Z_c; why = 'timing lift failed';
            return;
        end
    end
    G = @(z) [Residual(z, Para); (z([1 2 4:13]) - q_c).' * u - h];
    try
        [Z, ~, flag] = fsolve(G, guess, numOPTS);
    catch ME
        Z = guess; why = ['solver error: ' ME.message];
        return;
    end
    Z = EventTimingRegulation(Z);
    residual = norm(Residual(Z, Para), inf);
    tol = 1e-9; if Z(1) >= 15, tol = 1e-6; end
    if flag <= 0 || ~(residual <= tol)
        why = 'corrector did not converge';
        return;
    end
    if abs((Z([1 2 4:13]) - q_c).' * u - h) > 1e-6*max(1, h)
        why = 'constraint not met';
        return;
    end
    ok = true; why = 'daughter';
end

function Z = Lift(Z_c, Para, u, h)
    % Full predictor Z_c + h*[dX; dE]: dX from the section direction (dy = 0),
    % dE the first-order response of the nine event times.
    dX = [u(1:2); 0; u(3:12)];
    epsilon = 1e-6;
    [~, base] = PoincareMap_Quadruped_v2(Z_c(1:13), Z_c(14:22), Para);
    [~, moved] = PoincareMap_Quadruped_v2(Z_c(1:13) + epsilon*dX, Z_c(14:22), Para);
    if ~base.accepted || ~moved.accepted
        Z = [];
        return;
    end
    dE = moved.E - base.E;
    dE(1:8) = mod(dE(1:8) + 0.5*base.E(9), base.E(9)) - 0.5*base.E(9);
    Z = EventTimingRegulation(Z_c + h*[dX; dE/epsilon]);
end

function r = Residual(z, Para)
    r = Quadrupedal_ZeroFun_v2(z(:).', Para(:).', 'skipSolve');
    r = r(:);
end

function d = Difference(Za, Zb)
    d = Za - Zb;
    d(14:21) = mod(d(14:21) + 0.5*Zb(22), Zb(22)) - 0.5*Zb(22);
end

%% Classification helpers
function sig = ParentSignatures(R, cols)
    window = max(1, cols(1) - 30):min(size(R,2), cols(2) + 30);
    sig = OrbitSignature(R(:, window));
end

function d = PolylineDistance(p, Q)
    if size(Q,2) == 1
        d = norm(p - Q); return;
    end
    A = Q(:,1:end-1); V = diff(Q, 1, 2); VV = max(sum(V.^2, 1), realmin);
    W = p - A;
    s = min(max(sum(W.*V, 1)./VV, 0), 1);
    d = min(vecnorm(W - V.*s));
end

function groups = Cluster(D, cosine)
    groups = {};
    assigned = false(1, size(D,2));
    for i = 1:size(D,2)
        if assigned(i), continue; end
        members = find(~assigned & (D(:,i).' * D >= cosine));
        assigned(members) = true;
        groups{end+1} = members; %#ok<AGROW>
    end
end

function [name, abbr] = SafeGait(Z)
    name = 'Unknown'; abbr = '?';
    try
        [name, abbr] = Gait_Identification(Z(:));
        name = char(string(name)); abbr = char(string(abbr));
    catch
    end
end
