function [S, info] = SpeedSignature(results, imageIndex)
%SPEEDSIGNATURE Phase-invariant orbit signature with signed mean speed.
%   S = SpeedSignature(RESULTS) returns a 24xN signature for 29xN RESULTS.
%   The first 23 rows are the metric OrbitSignature and row 24 is the
%   mean speed over the stride. Distances are Euclidean in these rows.
%   SpeedSignature(RESULTS, IMAGEINDEX) selects one of eight images, with
%   identity at 1, hind and fore swaps at 2 and 3, both swaps at 4, and the
%   mirrors of these at 5 through 8. Mirroring requires symmetric body
%   parameters and reverses the sign of row 24.
%   [S, INFO] also returns the original meanSpeed, the imaged orbit's
%   residual, and a logical valid mask. Invalid columns of S are all NaN.

    if nargin < 2, imageIndex = 1; end
    validateattributes(results, {'numeric'}, {'2d', 'nrows', 29, 'real'}, ...
        mfilename, 'results');
    validateattributes(imageIndex, {'numeric'}, {'scalar', 'real', ...
        'integer', '>=', 1, '<=', 8}, mfilename, 'imageIndex');

    mirrored = imageIndex >= 5;
    if mirrored
        assert(all(abs(results(27:29,:) - [0; 0.5; 1]) <= 1e-12, 'all'), ...
            'SpeedSignature:MirrorParameters', ...
            'Mirror images require parameters osa=0, lb=0.5 and krl=1.');
    end

    [signature, orbit] = OrbitSignature(OrbitImage(results, imageIndex));
    signature = MetricSignature(signature);
    adm = ContactAdmissibility(results);
    speed = adm.meanSpeed;
    if mirrored, speed = -speed; end
    valid = all(isfinite(signature), 1) & adm.valid;
    S = [signature; speed];
    S(:,~valid) = NaN;
    info = struct('meanSpeed', adm.meanSpeed, 'residual', orbit.residual, ...
        'valid', valid);
end

function results = OrbitImage(results, imageIndex)
    % Mirrors BranchDaughters_Quadruped_v2: swap states and contact times.
    swaps = imageIndex - 1;
    if bitget(swaps, 1)
        rows = [6:7 10:11 14:15 18:19];
        results(rows,:) = results(rows([3 4 1 2 7 8 5 6]),:);
    end
    if bitget(swaps, 2)
        rows = [8:9 12:13 16:17 20:21];
        results(rows,:) = results(rows([3 4 1 2 7 8 5 6]),:);
    end
    if bitget(swaps, 3)
        results = MirrorOrbit(results);
    end
end

function signature = MetricSignature(signature)
    % Mirrors BranchDaughters_Quadruped_v2: identical infinite model
    % parameters contribute zero; the candidate filter checks parameters.
    parameters = signature(1:7,:);
    parameters(isinf(parameters)) = 0;
    signature(1:7,:) = parameters;
    signature(:,any(imag(signature) ~= 0, 1)) = NaN;
    signature = real(signature);
end
