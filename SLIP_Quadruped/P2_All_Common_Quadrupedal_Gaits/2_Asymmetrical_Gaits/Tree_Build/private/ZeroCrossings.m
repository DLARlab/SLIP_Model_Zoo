function crossings = ZeroCrossings(values, cfg)
%ZEROCROSSINGS Mark changes of sign that represent crossings of zero.

    before = values(1:end-1);
    after = values(2:end);
    % Ignore noise on paired legs and the angle wrap at half a stride.
    crossings = before.*after < 0 & max(abs(before), abs(after)) > cfg.crossingNoise & ...
        abs(before) < cfg.crossingAngle;
end
