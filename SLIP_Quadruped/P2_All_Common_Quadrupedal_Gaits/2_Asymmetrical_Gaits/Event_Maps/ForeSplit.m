function m = ForeSplit(results)
%FORESPLIT Measure the signed mid-stance phase split of the fore legs.
%   M = ForeSplit(RESULTS) returns one wrapped phase difference per column
%   of the 29xK branch. The right fore mid-stance is measured relative to
%   the left fore mid-stance, in strides.
%
%   See also E2Evaluate, FollowDaughter_Quadruped_v2.

    validateattributes(results, {'numeric'}, {'2d', 'nrows', 29, 'real'}, mfilename, 'results');
    period = results(22, :);
    timing = mod(results(14:21, :), period);
    mid = @(leg) timing(2*leg-1, :) + mod(timing(2*leg, :) - timing(2*leg-1, :), period)/2;
    phase = (mid(4) - mid(2))./period;
    m = phase - round(phase);
end
