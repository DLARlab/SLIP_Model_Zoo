% e1sheet3: E1 crossing in J at ll 0.80 versus speed, on orbit B (11a.1 path) and orbit A (walked from ll 0.70)
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
a = load(fullfile(here, 'E1_path_ll0p70.mat')); A = a.result.lo.state;
b = load(fullfile(here, 'E1_path_ll0p80.mat')); B = b.result.lo.state;
cfg = EventMapSettings(); o = cfg.speedTrack;
T3 = [1.034; 0.80];
SA = A; p0 = SA.Para(3:4); n = ceil(norm(T3 - p0)/0.005);
for j = 1:n, P = SA.Para; P(3:4) = p0 + j/n*(T3 - p0); SA = TrackFixedSpeed_Quadruped_v2(SA, P, o); end
for sheet = ["B", "A"]
    if sheet == "B", st = B; else, st = SA; end
    for v = [0.01 0.005 0.0025 0.00125 0.000625 0.0003125]
        st.speed = v; t0 = tic; P0 = st.Para;
        [g0, st1, info] = E1Evaluate(st, P0);
        if ~strcmp(info.status, 'ok'), fprintf('%s v %g: start %s\n', sheet, v, info.status); break; end
        D = zeros(7,1); D(3) = sign(g0);
        r = BracketEvent_Quadruped_v2(@E1Evaluate, st1, @(s) P0 + s*D, 0.08, ...
            struct('Step', 0.005, 'MinStep', 0.000625, 'Tolerance', 2.5e-4, 'Verbose', false));
        if ~strcmp(r.status, 'event'), fprintf('%s v %g: %s\n', sheet, v, r.status); break; end
        m = ContactMargins_Quadruped_v2(r.lo.state.Z, r.lo.state.Para);
        fprintf('%s v %-9g start J %.5f g %+.2e | E1 at J %.6f | E %.6f | leg %d ph %.3f | %.0f s\n', ...
            sheet, v, P0(3), g0, r.ParaEvent(3), m.energy, m.pullLeg, m.phase, toc(t0));
        st = r.lo.state;
    end
end
