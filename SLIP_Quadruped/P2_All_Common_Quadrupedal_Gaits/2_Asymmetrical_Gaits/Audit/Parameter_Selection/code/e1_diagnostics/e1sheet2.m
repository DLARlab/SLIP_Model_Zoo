% e1sheet2: do the two speed-0.01 orbits at (J 1.034, ll 0.80) merge at lower speed?
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
a = load(fullfile(here, 'E1_path_ll0p70.mat')); A = a.result.lo.state;
b = load(fullfile(here, 'E1_path_ll0p80.mat')); B = b.result.lo.state;
cfg = EventMapSettings(); o = cfg.speedTrack;
T3 = [1.034; 0.80]; speeds = [0.005 0.0025 0.00125 0.000625];
% sheet A at T3 (small steps at speed 0.01 from ll 0.70), sheet B at T3 (from the ll 0.80 path)
SA = Walk(A, T3, 0.005, o); P = B.Para; P(3:4) = T3; SB = TrackFixedSpeed_Quadruped_v2(B, P, o);
% route C: lower the speed first at ll 0.70, then walk to T3 at that low speed
SC = A; for v = speeds(1:3), SC.speed = v; SC = TrackFixedSpeed_Quadruped_v2(SC, SC.Para, o); end
SC = Walk(SC, T3, 0.005, o);
Show('A v 0.01', SA); Show('B v 0.01', SB);
for v = speeds
    SA.speed = v; [SA, ia] = TrackFixedSpeed_Quadruped_v2(SA, SA.Para, o);
    SB.speed = v; [SB, ib] = TrackFixedSpeed_Quadruped_v2(SB, SB.Para, o);
    Show(sprintf('A v %g %s', v, ia.status), SA); Show(sprintf('B v %g %s', v, ib.status), SB);
    fprintf('    |Z_A - Z_B| = %.3e\n', norm(SA.Z(1:21) - SB.Z(1:21)));
    if v == 0.00125
        Show('C v 0.00125 (walked low)', SC);
        fprintf('    |Z_C - Z_A| = %.3e, |Z_C - Z_B| = %.3e\n', norm(SC.Z(1:21) - SA.Z(1:21)), norm(SC.Z(1:21) - SB.Z(1:21)));
    end
end
function st = Walk(st, T, h, o)
    p0 = st.Para(3:4); n = max(1, ceil(norm(T - p0)/h));
    for j = 1:n
        P = st.Para; P(3:4) = p0 + j/n*(T - p0);
        [st2, info] = TrackFixedSpeed_Quadruped_v2(st, P, o);
        if ~strcmp(info.status, 'ok'), fprintf('walk failed at step %d/%d\n', j, n); return; end
        st = st2;
    end
end
function Show(tag, st)
    m = ContactMargins_Quadruped_v2(st.Z, st.Para);
    fprintf('%-26s J %.4f ll %.4f | g %+.3e leg %d ph %.3f | E %.6f | T %.6f | v %.6g\n', ...
        tag, st.Para(3), st.Para(4), m.pull, m.pullLeg, m.phase, m.energy, st.Z(22), m.meanSpeed);
end
