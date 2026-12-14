function [jumps, info] = BranchJumps(results, opts)
%BRANCHJUMPS Classify isolated jumps in a stored periodic solution branch.
%   JUMPS = BranchJumps(RESULTS) uses BranchBreaks on the 29xN branch to
%   find jumps. Each pair is compared at both orbits' apexes. A jump is a
%   "section" switch when either stored state is close to an apex of the
%   other orbit, or a "hole" when both comparisons exceed the cutoff.
%   JUMPS lists the column before each jump, the step and medianStep from
%   BranchBreaks, kind, the smallest apex distance, the stride mean speeds
%   and apex counts before and after, and a note. When integration fails,
%   kind is "unknown", orbit measurements are NaN, and note gives the error.
%
%   BranchJumps(RESULTS, OPTS) accepts SectionFactor (default 10), the
%   apex distance cutoff as a multiple of the median step. MedianFactor,
%   NeighbourFactor, and MinStep are passed to BranchBreaks.
%
%   [JUMPS, INFO] also returns INFO.medianStep and INFO.breaks, the logical
%   mask of candidate jumps from BranchBreaks.
%
%   See also BranchBreaks, ApexStructure.

    if ~isnumeric(results) || ~isreal(results) || ~ismatrix(results) || size(results, 1) ~= 29
        error('BranchJumps:InvalidResults', 'results must be a real numeric 29-by-N branch.');
    end
    if nargin < 2 || isempty(opts), opts = struct(); end
    if ~isstruct(opts) || ~isscalar(opts)
        error('BranchJumps:InvalidOptions', 'opts must be a scalar struct.');
    end
    sectionFactor = 10;
    if isfield(opts, 'SectionFactor')
        validateattributes(opts.SectionFactor, {'numeric'}, {'real', 'finite', 'scalar', 'nonnegative'}, ...
            mfilename, 'opts.SectionFactor');
        sectionFactor = double(opts.SectionFactor);
        opts = rmfield(opts, 'SectionFactor');
    end

    [breaks, breakInfo] = BranchBreaks(results, opts);
    info = struct('medianStep', breakInfo.medianStep, 'breaks', breaks);
    column = breakInfo.columns(:);
    count = numel(column);
    step = reshape(breakInfo.steps(column), [], 1);
    medianStep = repmat(info.medianStep, count, 1);
    kind = repmat("unknown", count, 1);
    distance = NaN(count, 1);
    speedBefore = NaN(count, 1);
    speedAfter = NaN(count, 1);
    apexBefore = NaN(count, 1);
    apexAfter = NaN(count, 1);
    note = strings(count, 1);

    for i = 1:count
        k = column(i);
        pair = double(results(:, k:k + 1));
        states = pair(1:13, :);
        states(3, :) = 0;
        try
            integratedColumn = k;
            [before, vBefore] = IntegrateOrbit(pair(:, 1));
            integratedColumn = k + 1;
            [after, vAfter] = IntegrateOrbit(pair(:, 2));
        catch ME
            note(i) = sprintf('Column %d: %s', integratedColumn, ME.message);
            continue;
        end
        if isempty(before) && isempty(after)
            note(i) = "Neither orbit has an apex.";
        end

        distance(i) = min(ApexDistance(before, states(:, 2)), ApexDistance(after, states(:, 1)));
        speedBefore(i) = vBefore;
        speedAfter(i) = vAfter;
        apexBefore(i) = numel(before);
        apexAfter(i) = numel(after);
        if isfinite(distance(i)) && distance(i) <= sectionFactor * info.medianStep
            kind(i) = "section";
        else
            kind(i) = "hole";
        end
    end
    jumps = table(column, step, medianStep, kind, distance, speedBefore, speedAfter, apexBefore, apexAfter, note);
end

function [apex, speed] = IntegrateOrbit(solution)
    [apex, stride] = ApexStructure(solution(1:22), solution(23:29));
    if isempty(stride.T) || any(~isfinite(stride.T(:))) || any(~isfinite(stride.Y(:)))
        error('BranchJumps:InvalidStride', 'Stride integration returned an empty or nonfinite trajectory.');
    end
    duration = stride.T(end) - stride.T(1);
    period = solution(22);
    if ~isfinite(period) || period <= 0 || duration <= 0 || ...
            abs(duration - period) > max(1e-12, 16 * eps(period))
        error('BranchJumps:IncompleteStride', 'Stride integration did not reach the stored period.');
    end
    speed = (stride.Y(end, 1) - stride.Y(1, 1)) / duration;
    if ~isfinite(speed)
        error('BranchJumps:InvalidStride', 'Stride integration returned a nonfinite mean speed.');
    end
end

function distance = ApexDistance(apex, reference)
    distance = Inf;
    if ~isempty(apex)
        distance = min(vecnorm([apex.state] - reference, 2, 1));
    end
end
