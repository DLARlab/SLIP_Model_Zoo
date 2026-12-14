function [results, info] = SymmetricPolish(results, gaitClass, opts)
%SYMMETRICPOLISH Correct periodic orbits onto a specified gait symmetry.
%   [RESULTS, INFO] = SymmetricPolish(RESULTS, GAITCLASS) corrects each 29x1
%   column in a branch using its stored apex and fixed parameters.
%   GAITCLASS is 'symmetric' (left and right legs half a stride apart
%   within each hip), 'PC' (also BL with FL), 'TR' (also BL with FR),
%   'APC' (only BL with FL and BR with FR) or 'ATR' (only BL with FR and
%   FL with BR). The constraints apply to touchdown and liftoff alike.
%
%   SymmetricPolish(RESULTS, GAITCLASS, OPTS) overrides MaxIterations (8),
%   Tolerance (1e-12), MaxChange (1e-4) and RankTolerance (1e-6).
%   RankTolerance must be in (0, 1]. The SVD step drops singular values
%   below RankTolerance times the largest. Accepted columns have their
%   event times wrapped and meet separate 1e-10 bounds on the periodic
%   residual and the largest class constraint. MaxChange bounds the
%   difference between the stored inputs and wrapped outputs.
%   INFO(j) gives the status ('polished', 'unchanged' for zero Newton
%   steps, or 'rejected'), the infinity norms residualBefore/After and
%   constraintBefore/After, and changeNorm (infinity norm in rows 1:22).
%   droppedRank counts the singular values dropped for the last Newton
%   step, or is zero if no step was taken.
%   After values and changeNorm describe the returned column. A rejected
%   column keeps its input values exactly.

    if ~isfloat(results) || ~ismatrix(results) || ~isreal(results) || size(results, 1) ~= 29
        error('SymmetricPolish:InvalidResults', 'Expected a real 29-by-N floating-point matrix.');
    end
    if nargin < 3 || isempty(opts), opts = struct(); end
    opts = PolishOptions(opts);
    pairs = ClassPairs(gaitClass);
    acceptTolerance = 1e-10;

    info = repmat(struct('status', 'rejected', 'residualBefore', Inf, 'residualAfter', Inf, ...
        'constraintBefore', Inf, 'constraintAfter', Inf, 'changeNorm', 0, ...
        'droppedRank', 0), 1, size(results, 2));
    for j = 1:size(results, 2)
        original = double(results(1:22, j));
        para = double(results(23:29, j));
        z = original;
        [r, c] = OrbitEquations(z, para, pairs);
        info(j).constraintBefore = norm(c, inf);
        info(j).constraintAfter = info(j).constraintBefore;
        if isempty(r), continue; end
        info(j).residualBefore = norm(r, inf);
        info(j).residualAfter = info(j).residualBefore;

        steps = 0;
        for iteration = 1:opts.MaxIterations
            equations = [r; c];
            if norm(equations, inf) < opts.Tolerance, break; end
            J = CentralJacobian(z, para, pairs, numel(equations));
            if isempty(J)
                r = [];
                break;
            end

            [U, S, V] = svd(J, 'econ');
            s = diag(S);
            keep = s > 0 & s >= opts.RankTolerance*s(1);
            if ~any(keep), break; end
            dz = -V(:, keep) * ((U(:, keep).' * equations) ./ s(keep));
            z = z + dz;
            steps = steps + 1;
            info(j).droppedRank = nnz(~keep);
            [r, c] = OrbitEquations(z, para, pairs);
            if isempty(r), break; end
        end
        if isempty(r), continue; end

        candidate = EventTimingRegulation(cast(z, 'like', results));
        if ~isequal(double(candidate), z)
            [r, c] = OrbitEquations(double(candidate), para, pairs);
        end
        changeNorm = norm(double(candidate) - original, inf);
        if isempty(r) || norm(r, inf) > acceptTolerance || ...
                norm(c, inf) > acceptTolerance || changeNorm > opts.MaxChange
            continue;
        end

        results(1:22, j) = candidate;
        info(j).status = 'unchanged';
        if steps > 0, info(j).status = 'polished'; end
        info(j).residualAfter = norm(r, inf);
        info(j).constraintAfter = norm(c, inf);
        info(j).changeNorm = changeNorm;
    end
end

function opts = PolishOptions(user)
    if ~isstruct(user) || ~isscalar(user)
        error('SymmetricPolish:InvalidOptions', 'Expected a scalar options struct.');
    end
    opts = struct('MaxIterations', 8, 'Tolerance', 1e-12, 'MaxChange', 1e-4, ...
        'RankTolerance', 1e-6);
    names = fieldnames(user);
    for k = 1:numel(names)
        name = names{k};
        if ~isfield(opts, name)
            error('SymmetricPolish:UnknownOption', 'Unknown option ''%s''.', name);
        end
        opts.(name) = user.(name);
    end
    validateattributes(opts.MaxIterations, {'numeric'}, {'scalar', 'real', 'finite', 'integer', 'nonnegative'});
    validateattributes(opts.Tolerance, {'numeric'}, {'scalar', 'real', 'finite', 'positive'});
    validateattributes(opts.MaxChange, {'numeric'}, {'scalar', 'real', 'finite', 'nonnegative'});
    validateattributes(opts.RankTolerance, {'numeric'}, {'scalar', 'real', 'finite', 'positive', '<=', 1});
    opts.RankTolerance = double(opts.RankTolerance);
end

function pairs = ClassPairs(gaitClass)
    % Each row specifies minuend, subtrahend and offset in strides.
    halfStride = [18 14 0.5; 19 15 0.5; 20 16 0.5; 21 17 0.5];
    pace = [16 14 0; 17 15 0];
    trot = [20 14 0; 21 15 0];
    switch lower(gaitClass)
        case 'symmetric'
            pairs = halfStride;
        case 'pc'
            pairs = [halfStride; pace];
        case 'tr'
            pairs = [halfStride; trot];
        case 'apc'
            pairs = [pace; 20 18 0; 21 19 0];
        case 'atr'
            pairs = [trot; 18 16 0; 19 17 0];
        otherwise
            error('SymmetricPolish:UnknownClass', 'Expected symmetric, PC, TR, APC or ATR.');
    end
end

function [r, c] = OrbitEquations(z, para, pairs)
    r = [];
    c = Inf(size(pairs, 1), 1);
    T = z(22);
    if T <= 0 || any(~isfinite(z)), return; end

    phaseDiff = (z(pairs(:, 1)) - z(pairs(:, 2)) - pairs(:, 3)*T) / T;
    if any(~isfinite(phaseDiff)), return; end
    c = 0.5 - mod(0.5 - phaseDiff, 1);  % (-0.5, 0.5] strides
    try
        r = Quadrupedal_ZeroFun_v2(z.', para.', 'skipSolve');
    catch
        % A failed stride integration makes this iterate unusable.
        return;
    end
    r = r(:);
    if ~isreal(r) || any(~isfinite(r)), r = []; end
end

function J = CentralJacobian(z, para, pairs, equationCount)
    J = zeros(equationCount, numel(z));
    for i = 1:numel(z)
        h = 1e-7*max(1, abs(z(i)));
        plus = z; plus(i) = plus(i) + h;
        minus = z; minus(i) = minus(i) - h;
        [rPlus, cPlus] = OrbitEquations(plus, para, pairs);
        [rMinus, cMinus] = OrbitEquations(minus, para, pairs);
        if isempty(rPlus) || isempty(rMinus)
            J = [];
            return;
        end
        J(:, i) = ([rPlus; cPlus] - [rMinus; cMinus]) / (2*h);
    end
    if any(~isfinite(J(:))), J = []; end
end
