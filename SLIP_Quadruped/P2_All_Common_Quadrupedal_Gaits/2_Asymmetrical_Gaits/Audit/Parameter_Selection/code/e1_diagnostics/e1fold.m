function e1fold()
% e1fold: (a) the descent at (J 0.969375, ll 0.70) that reported a fold at speed 0.040 while J 0.97 joins;
% (b) routes for carrying the speed-0.4 anchor from (1.0, 0.80) to (1.10, 1.0).
cfg = EventMapSettings(); here = cfg.outFolder;
s = load(fullfile(here, 'E1_main_path_ll0p70.mat')); r = s.result;
st = r.lo.state; fprintf('lo state at J %.6f ll %.2f\n', st.Para(3), st.Para(4));
for J = [0.969375 0.97]
    P = st.Para; P(3) = J; c = TrackFixedSpeed_Quadruped_v2(st, P, cfg.speedTrack);
    d = DescendToRest_Quadruped_v2(c, cfg.main.descend);
    n = numel(d.speed);
    fprintf('\nJ %.6f: %s, %d cols, fold %.5f at col %g, gmin %+.3e at speed %.4f\n', J, d.status, n, d.fold.speed, d.fold.index, d.gmin, d.gminSpeed);
    dv = diff(d.speed);
    fprintf('   speed increases at cols: %s\n', mat2str(find(dv > 0) + 1));
    for k = max(1, n-25):n
        fprintf('   col %3d speed %.6f E %.6f g %+.3e leg %d\n', k, d.speed(k), d.energy(k), d.g(k), d.leg(k));
    end
end
a = E1MainStartState('10_20_1_ll0p8');
routes = {{[1.0; 1.0], [1.10; 1.0]}, {[1.10; 1.0]}};
for i = 1:numel(routes)
    x = a; ok = true;
    for w = 1:numel(routes{i})
        [x, info] = E1MainCarry(x, routes{i}{w});
        if ~strcmp(info.status, 'ok'), fprintf('route %d leg %d: %s\n', i, w, info.message); ok = false; break; end
    end
    if ok, m = ContactMargins_Quadruped_v2(x.Z, x.Para); fprintf('route %d ok: J %.3f ll %.3f E %.6f g %+.3e\n', i, x.Para(3), x.Para(4), m.energy, m.pull); end
end
% straight line with step 0.005, reporting residual at each step near ll 0.99
x = a; T = [1.10; 1.0]; p0 = x.Para(3:4); n = ceil(norm(T - p0)/0.005);
for j = 1:n
    P = x.Para; P(3:4) = p0 + j/n*(T - p0);
    [y, info] = TrackFixedSpeed_Quadruped_v2(x, P, cfg.speedTrack);
    if ~strcmp(info.status, 'ok'), fprintf('step-0.005 line failed at %d/%d (J %.5f ll %.5f) residual %.3e\n', j, n, P(3), P(4), info.residual); break; end
    if j >= n - 6, m = ContactMargins_Quadruped_v2(y.Z, y.Para); fprintf('   %d/%d J %.5f ll %.5f jump %.3e E %.6f g %+.3e\n', j, n, P(3), P(4), info.jump, m.energy, m.pull); end
    x = y;
end
end
