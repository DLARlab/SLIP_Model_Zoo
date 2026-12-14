% e1vshift: how the E1 crossing on J moves with BG2's fixed speed, at ll 0.70 and 0.80
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
for name = ["ll0p70", "ll0p80"]
    item = load(fullfile(here, "E1_path_" + name + ".mat"), 'result'); r = item.result;
    for v = [0.01 0.005 0.0025]
        st = r.lo.state; st.speed = v; P = r.lo.state.Para;
        t0 = tic; [g0, st, info] = E1Evaluate(st, P);
        if ~strcmp(info.status, 'ok'), fprintf('%s v %.4g start %s\n', name, v, info.status); continue; end
        sgn = sign(g0); D = zeros(7,1); D(3) = sgn;
        b = BracketEvent_Quadruped_v2(@E1Evaluate, st, @(s) P + s*D, 0.05, ...
            struct('Step', 0.005, 'MinStep', 0.000625, 'Tolerance', 2.5e-4, 'Verbose', false));
        Jhi = NaN; if ~isempty(b.hi), Jhi = b.hi.state.Para(3); end
        Jlo = NaN; if ~isempty(b.lo), Jlo = b.lo.state.Para(3); end
        fprintf('%s v %.4g: g(Jlo=%.6f) %+.3e | %s J %.6f [%.6f %.6f] | E %.6f | %d evals %.0f s\n', ...
            name, v, P(3), g0, b.status, b.ParaEvent(3), Jlo, Jhi, info.energy, height(b.table)+1, toc(t0));
    end
end
