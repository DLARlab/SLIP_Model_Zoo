function e1ll1()
% ll 1: why does BG2 at speed 0.01 stop below J 1.59? Continue BG2 at fixed parameters around it.
cfg = EventMapSettings(); s = E1StartState('10_20_2');
for J = [1.98:-0.02:1.62, 1.6, 1.595, 1.5925]
    P = s.Para; P(3) = J; [g, s, i] = E1Evaluate(s, P); if ~strcmp(i.status, 'ok'), fprintf('fail at %.4f\n', J); return; end
end
fprintf('at J %.4f g %.4g E %.6f\n', s.Para(3), g, i.energy);
o = cfg.track.numOPTS; ro = cfg.track.runOptions; ro.AllowNegativeSpeed = true; ro.MaxIterationsPerDirection = 120; ro.LogFolder = tempname; mkdir(ro.LogFolder);
% second seed: same orbit at speed 0.012
z2 = fsolve(@(z) Res(z, s.Para, 0.012), s.Z, o);
for d = 1:2
    if d == 1, a = s.Z; b = z2; else, a = z2; b = s.Z; end
    [~, R] = evalc('NumericalContinuation1D_Quadruped_v2(a, b, s.Para, 0.02, o, ro)');
    A = ContactAdmissibility(R); n = size(R,2);
    fprintf('\ndirection %d (%s speed): %d cols\n', d, ternary(d==1,'rising','falling'), n);
    for c = [1:2:min(n,40), 41:5:n]
        if c > n, break; end
        m = ContactMargins_Quadruped_v2(R(1:22,c), R(23:29,c));
        fprintf('  col %3d speed %+.5f E %.6f T %.4f g %+.3e leg %d ph %.2f\n', c, A.meanSpeed(c), A.energy(c), R(22,c), m.pull, m.pullLeg, m.phase);
    end
    save(sprintf('/private/tmp/claude-501/s/958974890817/scratchpad/e1ll1_dir%d.mat', d), 'R');
end
end
function r = Res(z, P, v)
c = ContactAdmissibility([z; P]); r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); c.meanSpeed - v];
end
function x = ternary(c, a, b), if c, x = a; else, x = b; end, end
