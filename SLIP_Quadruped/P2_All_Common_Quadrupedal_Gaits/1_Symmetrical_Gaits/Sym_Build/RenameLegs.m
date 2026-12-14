function [results, info] = RenameLegs(results, swap)
%RENAMELEGS Swap leg labels on a branch and restore the canonical apex.
%   RESULTS = RenameLegs(RESULTS, SWAP) takes a 29xN branch, with one
%   solution per column. SWAP is 'hind' (BL and BR), 'fore' (FL and FR),
%   or 'both'. Each orbit is re-anchored by PoincareSectionRegulation
%   using its default rule, then its event times are wrapped.
%
%   [RESULTS, INFO] = RenameLegs(...) reports the infinity norms of the
%   periodic residual of the input and returned columns (residualBefore
%   and residualAfter), and the regulator's poincareStatus for each column.
%   A failed or nonfinite residual evaluation is reported as NaN.

    if ~isnumeric(results) || ~ismatrix(results) || size(results, 1) ~= 29
        error('RenameLegs:InvalidResults', 'results must be a 29xN matrix.');
    end

    hindRows = [6:7 10:11 14:15 18:19];
    foreRows = [8:9 12:13 16:17 20:21];
    pairOrder = [3:4 1:2 7:8 5:6];
    rows = 1:29;
    switch swap
        case 'hind'
            rows(hindRows) = hindRows(pairOrder);
        case 'fore'
            rows(foreRows) = foreRows(pairOrder);
        case 'both'
            rows(hindRows) = hindRows(pairOrder);
            rows(foreRows) = foreRows(pairOrder);
        otherwise
            error('RenameLegs:InvalidSwap', 'swap must be ''hind'', ''fore'' or ''both''.');
    end

    N = size(results, 2);
    if nargout > 1
        info = repmat(struct('residualBefore', NaN, 'residualAfter', NaN, ...
            'poincareStatus', ''), 1, N);
        for j = 1:N
            info(j).residualBefore = PeriodicResidualNorm(results(:, j));
        end
    end

    [results, regInfo] = PoincareSectionRegulation(results(rows, :));
    for j = 1:N
        results(1:22, j) = EventTimingRegulation(results(1:22, j));
        if nargout > 1
            info(j).residualAfter = PeriodicResidualNorm(results(:, j));
            info(j).poincareStatus = regInfo(j).status;
        end
    end
end

function value = PeriodicResidualNorm(column)
    value = NaN;
    try
        residual = Quadrupedal_ZeroFun_v2(column(1:22).', column(23:29).', 'skipSolve');
        if ~isempty(residual) && all(isfinite(residual))
            value = norm(residual, inf);
        end
    catch
        % Leave the failed diagnostic as NaN so the regulator status is reported.
    end
end
