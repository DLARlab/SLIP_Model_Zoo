% e1vshift2: E1 crossing on J at smaller BG2 speeds (chained in speed), ll 0.70
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
item = load(fullfile(here, "E1_path_ll0p70.mat"), 'result'); r = item.result;
st = r.lo.state; P0 = r.lo.state.Para;
for v = [0.005 0.0025 0.00125 0.000625 0.0003125]
    st.speed = v; t0 = tic;
    % start a little left of the last crossing so the march is short
    [g0, st1, info] = E1Evaluate(st, P0);
    if ~strcmp(info.status, 'ok'), fprintf('v %.6g start %s at J %.6f\n', v, info.status, P0(3)); break; end
    D = zeros(7,1); D(3) = sign(g0);
    b = BracketEvent_Quadruped_v2(@E1Evaluate, st1, @(s) P0 + s*D, 0.08, ...
        struct('Step', 0.005, 'MinStep', 0.000625, 'Tolerance', 2.5e-4, 'Verbose', false));
    Jhi = NaN; if ~isempty(b.hi), Jhi = b.hi.state.Para(3); end
    m = ContactMargins_Quadruped_v2(st1.Z, st1.Para);
    fprintf('v %.6g: start J %.6f g %+.3e res %.1e | %s J %.6f (hi %.6f) | E %.6f | %d evals %.0f s\n', ...
        v, P0(3), g0, info.residual, b.status, b.ParaEvent(3), Jhi, m.energy, height(b.table)+1, toc(t0));
    if ~strcmp(b.status, 'event'), break; end
    % next speed starts from this speed's lo end, 0.004 left of the crossing
    st = b.lo.state; P0 = b.lo.state.Para; P0(3) = P0(3) - 0.004;
    [~, st, info] = E1Evaluate(st, P0);
    if ~strcmp(info.status, 'ok'), fprintf('step back failed at J %.6f\n', P0(3)); break; end
end
