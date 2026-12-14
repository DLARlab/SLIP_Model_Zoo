function e1lost()
% Why is the BIP->BG2 crossing lost between J 1.04 and 1.0425 at ll 0.80?
cfg = EventMapSettings(); o = cfg.track; o.Steps = 32; o.MaxSteps = 32;
s = E1StartState('10_20_1_ll0p8');
for J = [1.02 1.04]
    P = s.Para; P(3) = J; [~, s, i] = E1Evaluate(s, P); fprintf('J %.4f: %s, junction E %.6f\n', J, i.status, s.energy);
end
for J = [1.04 1.0425]
    P = s.Para; P(3) = J;
    [~, info] = TrackCrossing_Quadruped_v2(s, P, o);
    R = info.stretch; a = ContactAdmissibility(R); n = size(R,2);
    fprintf('\n== J %.4f: status %s (%s); stretch %d cols, E %.5f..%.5f\n', J, info.status, info.message, n, min(a.energy), max(a.energy));
    if n < 4, continue; end
    lf = [tempname '.log'];
    F = FloquetAnalysis_Quadruped_v2(R, 1:n, [], struct('Verbose', false, 'LogFile', lf));
    B = F.bifurcations;
    for k = 1:numel(B)
        d = B(k).direction(:); c = abs(s.direction' * d)/norm(d);
        o1 = sign(diff(real(B(k).multiplier)) * diff(a.energy(B(k).columns)));
        fprintf('  %s cols %s mode %d mult %s E %.6f cos %.3f orient %+d\n', B(k).type, mat2str(B(k).columns), B(k).mode, mat2str(real(B(k).multiplier), 5), a.energy(B(k).columns(1)), c, o1);
    end
    % multipliers nearest 1 (excluding trivial) per column
    lam = F.multipliers; triv = F.trivial;
    for c = 1:n
        l = lam(:, c); l(logical(triv(:, c))) = NaN; [~, q] = min(abs(l - 1));
        if mod(c, 2) == 1 || c == n
            fprintf('  col %2d E %.6f push %d nearest-1 multiplier %s (mode %d)\n', c, a.energy(c), a.push(c), num2str(l(q), 6), q);
        end
    end
    fprintf('  stored direction vs previous: state E %.6f\n', s.energy);
end
end
