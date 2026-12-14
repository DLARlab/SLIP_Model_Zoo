function e1speeds()
% ll 1: follow BG2 orbits at several fixed speeds from J 2 down; where does each stop, and its push margin.
cfg = EventMapSettings(); o = cfg.speedTrack;
r = load('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_2/C2/C2_BG2_10_20_2.mat'); R = r.results; A = ContactAdmissibility(R);
for v = [0.03 0.1 0.3 1.0]
    k = find(A.meanSpeed(1:end-1) <= v & A.meanSpeed(2:end) > v, 1); % first crossing from the BIP end
    s = struct('Para', R(23:29,k), 'Z', R(1:22,k), 'speed', v); [s, t] = TrackFixedSpeed_Quadruped_v2(s, s.Para, o);
    fprintf('\nspeed %.2f (BG2 cols %d-%d): start %s\n', v, k, k+1, t.status);
    J = 2; h = 0.02;
    while J > 1.0 && h >= 0.0025
        P = s.Para; P(3) = round((J - h)*1e6)/1e6; [s2, t] = TrackFixedSpeed_Quadruped_v2(s, P, o);
        if ~strcmp(t.status, 'ok'), h = h/2; continue; end
        s = s2; J = P(3); m = ContactMargins_Quadruped_v2(s.Z, s.Para); a = ContactAdmissibility([s.Z; s.Para]);
        if abs(mod(J, 0.1)) < 1e-9 || abs(mod(J, 0.1) - 0.1) < 1e-9 || h < 0.02
            fprintf('  J %.4f g %+.3e leg %d ph %.2f E %.5f T %.4f jump %.3g\n', J, m.pull, m.pullLeg, m.phase, a.energy, s.Z(22), t.jump);
        end
        h = 0.02;
    end
    fprintf('  stopped at J %.4f (step below 0.0025)\n', J);
end
end
