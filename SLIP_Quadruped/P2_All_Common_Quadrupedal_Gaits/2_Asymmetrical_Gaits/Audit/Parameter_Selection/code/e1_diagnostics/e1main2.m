function e1main2(which)
% e1main2: the tree's BG2 followed from anchor speed vA down to BIP, stopped at the first speed-0 crossing or
% the first speed fold; cheaper settings than e1main (vA 0.3, radius 0.02), to bracket where it stops reaching
% BIP pushing. which = "ll0p70" or "ll0p80"; "check" repeats e1main's J 1.0 and 1.034 at ll 0.80.
cfg = EventMapSettings(); o = cfg.speedTrack; vA = 0.3; radius = 0.02;
switch which
    case "ll0p70", set = '10_20_0p85_ll0p7'; Js = [0.95 1.00 1.02 1.04 1.06];  ll = 0.70;
    case "ll0p80", set = '10_20_1_ll0p8';    Js = [1.01 1.02 1.025 1.03];      ll = 0.80;
    case "check",  set = '10_20_1_ll0p8';    Js = [1.00 1.034];                ll = 0.80;
end
st = Anchor(set, vA, o); Show('anchor', st);
fprintf('\n   J       status  cols  secs   E0/Efold    v_fold    g0/g_fold    min g (speed)\n');
for J = Js
    st = Walk(st, [J; ll], 0.005, o);
    if abs(st.Para(3) - J) > 1e-9, fprintf('stop: could not reach J %.3f\n', J); break; end
    r = Down(st, vA, radius, cfg, o);
    fprintf('   %.3f  %-7s %4d  %4.0f   %.6f   %.5f   %+.3e   %+.3e (%.4f)\n', J, r.status, r.cols, r.secs, r.E, r.vfold, r.g, r.gmin, r.vgmin);
end
end

function r = Down(st, vA, radius, cfg, o)
s2 = st; s2.speed = vA*1.04; s2 = TrackFixedSpeed_Quadruped_v2(s2, st.Para, o);
no = cfg.track.numOPTS; ro = cfg.track.runOptions; ro.AllowNegativeSpeed = true; ro.CoupletChangeGraceSteps = 10000;
ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 400;
v = []; E = []; g = []; stop = false;
ro.Callbacks = struct('onAcceptedPoint', @Accept, 'onControl', @() stop);
t0 = tic;
[~, ~] = evalc('NumericalContinuation1D_Quadruped_v2(s2.Z, st.Z, st.Para, radius, no, ro)');
r = struct('status', 'max', 'cols', numel(v), 'secs', toc(t0), 'E', NaN, 'vfold', NaN, 'g', NaN, 'gmin', NaN, 'vgmin', NaN);
n = numel(v);
if n >= 2 && v(n) <= 0
    t = v(n-1)/(v(n-1) - v(n)); r.status = 'joins'; r.E = E(n-1) + t*(E(n)-E(n-1)); r.g = g(n-1) + t*(g(n)-g(n-1)); last = n-1;
elseif n >= 3 && v(n) > v(n-1) && v(n-1) < v(n-2)
    r.status = 'folds'; r.E = E(n-1); r.vfold = v(n-1); r.g = g(n-1); last = n-1;
else
    last = n;
end
[r.gmin, k] = min(g(1:last)); r.vgmin = v(k);
    function Accept(s)
        if stop || isempty(s.X), return; end
        x = [s.X(1:22); s.Para(:)];
        a = ContactAdmissibility(x); m = ContactMargins_Quadruped_v2(x(1:22), x(23:29));
        v(end+1) = a.meanSpeed; E(end+1) = a.energy; g(end+1) = m.pull;
        k = numel(v);
        if v(k) <= 0, stop = true; end
        if k >= 3 && v(k) > v(k-1) && v(k-1) < v(k-2), stop = true; end
    end
end

function st = Anchor(set, vA, o)
cfg = EventMapSettings(); folder = fullfile(cfg.dataRoot, set);
io = detectImportOptions(fullfile(folder, 'bifurcation_tree_edges.csv'));
io = setvartype(io, {'parent', 'daughter', 'daughter_columns'}, 'string');
edges = readtable(fullfile(folder, 'bifurcation_tree_edges.csv'), io);
m = startsWith(edges.parent, 'C0/C0_BIP') & startsWith(edges.daughter, 'C2/C2_BG2');
jc = str2double(edges.daughter_columns(m));
b = load(fullfile(folder, edges.daughter(m)), 'results'); R = b.results; n = size(R, 2);
v = NaN(1, n);
for c = 1:n, a = ContactAdmissibility(R(:,c)); v(c) = a.meanSpeed; end
if jc < n && v(min(jc+5,n)) > v(jc), cols = jc:n; else, cols = jc:-1:1; end
k = find(v(cols) >= vA, 1); seed = R(:, cols(k));
st = struct('Para', seed(23:29), 'Z', seed(1:22), 'speed', vA);
[st, t] = TrackFixedSpeed_Quadruped_v2(st, st.Para, o);
if ~strcmp(t.status, 'ok'), error('e1main2:AnchorSolve', '%s', t.message); end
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
fprintf('%-10s J %.4f ll %.4f | v %.6g | g %+.3e | E %.6f\n', tag, st.Para(3), st.Para(4), m.meanSpeed, m.pull, m.energy);
end
