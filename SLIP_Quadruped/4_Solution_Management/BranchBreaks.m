function [breaks, info] = BranchBreaks(results, opts)
%BRANCHBREAKS Locate isolated jumps between consecutive branch solutions.
%   BREAKS = BranchBreaks(RESULTS) returns a logical row vector with one
%   entry per pair of columns of the 29xN branch. A step is the Euclidean
%   distance between the stored apex states and periods (rows [1:13 22]).
%   The parameter rows are optional.
%   A jump must exceed all three thresholds below. Branches with fewer
%   than five solutions have no breaks.
%
%   BranchBreaks(RESULTS, OPTS) accepts a struct overriding the defaults:
%       MedianFactor      10    times the median step along the branch
%       NeighbourFactor    4    times the larger adjacent step
%       MinStep         0.05    minimum absolute step
%   At a branch endpoint, the missing adjacent step counts as zero.
%
%   [BREAKS, INFO] also returns steps, medianStep, and columns, the column
%   indices immediately before each break. A branch with no steps has a
%   medianStep of NaN.

    if ~isnumeric(results) || ~isreal(results) || ~ismatrix(results) || size(results, 1) < 22
        error('BranchBreaks:InvalidResults', 'results must be a real numeric branch with at least 22 rows.');
    end
    settings = struct('MedianFactor', 10, 'NeighbourFactor', 4, 'MinStep', 0.05);
    if nargin >= 2 && ~isempty(opts)
        if ~isstruct(opts) || ~isscalar(opts)
            error('BranchBreaks:InvalidOptions', 'opts must be a scalar struct.');
        end
        names = fieldnames(opts);
        for i = 1:numel(names)
            name = names{i};
            if ~isfield(settings, name)
                error('BranchBreaks:InvalidOptions', 'Unknown option ''%s''.', name);
            end
            validateattributes(opts.(name), {'numeric'}, {'real', 'finite', 'scalar', 'nonnegative'}, ...
                mfilename, ['opts.' name]);
            settings.(name) = double(opts.(name));
        end
    end

    steps = vecnorm(diff(double(results([1:13 22], :)), 1, 2), 2, 1);
    medianStep = median(steps);
    breaks = false(size(steps));
    if size(results, 2) >= 5
        neighbours = max([0 steps(1:end-1)], [steps(2:end) 0]);
        breaks = steps > settings.MedianFactor * medianStep & ...
            steps > settings.NeighbourFactor * neighbours & steps > settings.MinStep;
    end
    info = struct('steps', steps, 'medianStep', medianStep, 'columns', find(breaks));
end
