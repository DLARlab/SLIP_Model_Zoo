function e1fail()
% e1fail: why E1MainEvaluate fails at ll 1 for J >= 1.195 (and once at J 1.16) on the main_ll1 path.
cfg = EventMapSettings();
s = load(fullfile(cfg.outFolder, 'E1_main_path_ll1.mat')); r = s.result;
fprintf('path status %s, lo s %.4f\n', r.status, r.lo.s);
st = r.lo.state; fprintf('lo state J %.4f ll %.3f speed %.3f\n', st.Para(3), st.Para(4), st.speed);
for J = [1.195 1.20]
    [c, carry] = E1MainCarry(st, [J; 1.0]);
    fprintf('\nJ %.4f: carry %s (%d steps, %d halvings, jump %.3e)\n', J, carry.status, carry.steps, carry.halvings, carry.jump);
    if ~strcmp(carry.status, 'ok'), continue; end
    m = ContactMargins_Quadruped_v2(c.Z, c.Para); a = ContactAdmissibility([c.Z; c.Para]);
    fprintf('   anchor: speed %.6f E %.6f g %+.3e valid %d/%d\n', a.meanSpeed, a.energy, m.pull, a.valid, m.valid);
    o = cfg.main.descend; o.Verbose = true;
    d = DescendToRest_Quadruped_v2(c, o);
    fprintf('   descent: %s | %s | %d cols | %.1f s\n', d.status, d.message, numel(d.speed), d.seconds);
    n = numel(d.speed);
    for k = unique([1:10:n, max(1,n-5):n]), fprintf('   col %3d speed %.5f E %.6f g %+.3e\n', k, d.speed(k), d.energy(k), d.g(k)); end
    % seed solve at 1.04 * speed, and the raw continuation without callbacks for 20 steps
    s2 = c; s2.speed = 1.04*c.speed; [s2, t2] = TrackFixedSpeed_Quadruped_v2(s2, c.Para, cfg.speedTrack);
    fprintf('   seed at %.4f: %s residual %.2e\n', s2.speed, t2.status, t2.residual);
    ro = cfg.main.descend.runOptions; ro.AllowNegativeSpeed = true; ro.CoupletChangeGraceSteps = 10000;
    ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 20;
    try
        [txt, R, flags] = evalc('NumericalContinuation1D_Quadruped_v2(s2.Z, c.Z, c.Para, 0.02, cfg.main.descend.numOPTS, ro)');
        fprintf('   raw continuation: %d cols, flag %s\n', size(R,2), flags(1));
        for k = 1:min(5, size(R,2))
            a = ContactAdmissibility(R(:,k)); m = ContactMargins_Quadruped_v2(R(1:22,k), R(23:29,k));
            fprintf('      col %d speed %.5f valid %d/%d g %+.3e\n', k, a.meanSpeed, a.valid, m.valid, m.pull);
        end
        L = dir(fullfile(ro.LogFolder, '*.log')); t = fileread(fullfile(L(1).folder, L(1).name)); lines = splitlines(t);
        fprintf('   log tail:\n'); fprintf('      %s\n', lines{max(1,end-8):end});
    catch ME
        fprintf('   raw continuation threw: %s\n', ME.message);
    end
end
end
