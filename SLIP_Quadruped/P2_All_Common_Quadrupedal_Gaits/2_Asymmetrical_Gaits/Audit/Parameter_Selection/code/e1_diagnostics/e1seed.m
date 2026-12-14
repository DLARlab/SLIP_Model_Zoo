function e1seed()
% e1seed: at (J 1.20, ll 1) the descent's second seed (speed 1.04 x 0.4) fails. Which seed ratios solve,
% and does the descent then reach BIP or turn back?
cfg = EventMapSettings();
s = load(fullfile(cfg.outFolder, 'E1_main_path_ll1.mat')); st = s.result.lo.state;
c = E1MainCarry(st, [1.20; 1.0]);
for r = [1.04 1.02 1.01 1.005 0.995 0.99 0.98 0.96]
    x = c; x.speed = r*c.speed; [x, t] = TrackFixedSpeed_Quadruped_v2(x, c.Para, cfg.speedTrack);
    fprintf('ratio %.3f: %s residual %.2e jump %.3e\n', r, t.status, t.residual, t.jump);
end
% chained speeds upward in small steps
x = c;
for v = 0.4:0.002:0.43
    y = x; y.speed = v; [y, t] = TrackFixedSpeed_Quadruped_v2(y, c.Para, cfg.speedTrack);
    m = ContactMargins_Quadruped_v2(y.Z, y.Para);
    fprintf('chain v %.3f: %s jump %.3e E %.6f\n', v, t.status, t.jump, m.energy);
    if ~strcmp(t.status, 'ok'), break; end
    x = y;
end
o = cfg.main.descend; o.SpeedRatio = 0.99; o.Verbose = true;
% SpeedRatio < 1 is not supported by the current code (it always passes the seed first), so run the
% continuation here directly with the lower seed second.
lo = c; lo.speed = 0.99*c.speed; lo = TrackFixedSpeed_Quadruped_v2(lo, c.Para, cfg.speedTrack);
ro = o.runOptions; ro.AllowNegativeSpeed = true; ro.CoupletChangeGraceSteps = 10000;
ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 120;
[~, R, flags] = evalc('NumericalContinuation1D_Quadruped_v2(c.Z, lo.Z, c.Para, 0.02, o.numOPTS, ro)');
n = size(R,2); v = NaN(1,n); g = v; E = v;
for k = 1:n, a = ContactAdmissibility(R(:,k)); m = ContactMargins_Quadruped_v2(R(1:22,k), R(23:29,k)); v(k) = a.meanSpeed; g(k) = m.pull; E(k) = a.energy; end
fprintf('\nlower-seed continuation: %d cols, flag %s, speed %.4f..%.4f\n', n, flags(1), min(v), max(v));
for k = unique([1:10:n, n]), fprintf('   col %3d speed %+.5f E %.6f g %+.3e\n', k, v(k), E(k), g(k)); end
zc = find(diff(sign(v)) ~= 0, 1); if ~isempty(zc), fprintf('   first speed 0 between %d and %d, g %+.3e min g before %+.3e\n', zc, zc+1, g(zc), min(g(1:zc))); end
end
