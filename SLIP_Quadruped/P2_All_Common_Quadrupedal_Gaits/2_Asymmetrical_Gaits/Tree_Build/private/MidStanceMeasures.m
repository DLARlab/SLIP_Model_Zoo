function measures = MidStanceMeasures(results)
%MIDSTANCEMEASURES Measure hind-to-fore gaps and paired-leg phase splits.

    period = results(22, :);
    timing = mod(results(14:21, :), period);
    mid = @(leg) timing(2*leg-1, :) + mod(timing(2*leg, :) - timing(2*leg-1, :), period)/2;
    wrapPhase = @(phase) phase - round(phase);
    hind = exp(2i*pi*mid(1)./period) + exp(2i*pi*mid(3)./period);
    fore = exp(2i*pi*mid(2)./period) + exp(2i*pi*mid(4)./period);
    measures = struct('gap', angle(fore./hind)/(2*pi), ...
        'hindSplit', wrapPhase((mid(3) - mid(1))./period), ...
        'foreSplit', wrapPhase((mid(4) - mid(2))./period));
end
