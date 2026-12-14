function [a, c, p, residual] = FitSpeedPower(v, offset, grid)
%FITSPEEDPOWER Fit a power law to event offsets at nonzero speeds.
%   [A, C, P, RESIDUAL] = FitSpeedPower(V, OFFSET, GRID) solves a linear
%   least-squares fit of OFFSET = A + C*V.^P at each exponent in GRID.
%   P minimizes the sum of squared residuals, using the first grid value
%   on ties. RESIDUAL is the maximum absolute residual at that exponent.
%   Pairs with non-finite speed or offset are ignored. At least three
%   finite pairs are required.
%
%   See also RunE1, EventMapSettings.

    v = v(:);
    offset = offset(:);
    if numel(v) ~= numel(offset)
        error('FitSpeedPower:SizeMismatch', 'Speed and offset must have the same number of elements.');
    end
    finite = isfinite(v) & isfinite(offset);
    v = double(v(finite));
    offset = double(offset(finite));
    if numel(v) < 3
        error('FitSpeedPower:TooFew', 'At least three finite speed and offset pairs are required.');
    end
    validateattributes(grid, {'numeric'}, {'vector','real','finite','nonempty'}, mfilename, 'grid');

    intercept = ones(size(v));
    bestSum = Inf;
    for i = 1:numel(grid)
        power = double(grid(i));
        design = [intercept, v.^power];
        coefficients = design \ offset;
        errors = abs(offset - design*coefficients);
        sumSquared = sum(errors.^2);
        if i == 1 || sumSquared < bestSum
            bestSum = sumSquared;
            a = coefficients(1);
            c = coefficients(2);
            p = power;
            residual = max(errors);
        end
    end
end
