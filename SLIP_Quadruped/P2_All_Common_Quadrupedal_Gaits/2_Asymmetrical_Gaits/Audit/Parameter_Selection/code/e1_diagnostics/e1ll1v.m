% e1ll1v: at ll 1, the E1 crossing in J at speeds 0.01 and 0.0025, chained up from the low-speed curve's last point
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
c = load(fullfile(here, 'E1_curve_up.mat')); st = c.curve.ends(end).lo.state;
for v = [0.00125 0.0025 0.005 0.01]
    st.speed = v; P0 = st.Para; t0 = tic;
    [g0, st1, info] = E1Evaluate(st, P0);
    if ~strcmp(info.status, 'ok'), fprintf('v %g: start %s at J %.5f\n', v, info.status, P0(3)); break; end
    D = zeros(7,1); D(3) = sign(g0);
    r = BracketEvent_Quadruped_v2(@E1Evaluate, st1, @(s) P0 + s*D, 0.12, ...
        struct('Step', 0.005, 'MinStep', 0.000625, 'Tolerance', 2.5e-4, 'Verbose', false));
    if ~strcmp(r.status, 'event'), fprintf('v %g: start J %.5f g %+.2e | %s (failedAt %.5f)\n', v, P0(3), g0, r.status, P0(3)+D(3)*r.failedAt); break; end
    m = ContactMargins_Quadruped_v2(r.lo.state.Z, r.lo.state.Para);
    fprintf('v %-8g start J %.5f g %+.2e | E1 at J %.6f | E %.6f | leg %d ph %.3f | %.0f s\n', ...
        v, P0(3), g0, r.ParaEvent(3), m.energy, m.pullLeg, m.phase, toc(t0));
    st = r.lo.state;
end
% then march up in J at speed 0.01 from the crossing's push side, as 11a.1 did at ll 1
st.speed = 0.01; P = st.Para;
for J = P(3) + (0.01:0.01:0.08)
    P(3) = J; [g, st2, info] = E1Evaluate(st, P);
    if ~strcmp(info.status, 'ok'), fprintf('v 0.01 J %.4f: %s\n', J, info.status); break; end
    fprintf('v 0.01 J %.4f: g %+.3e E %.6f leg %d ph %.3f\n', J, g, info.energy, info.leg, info.phase); st = st2;
end
