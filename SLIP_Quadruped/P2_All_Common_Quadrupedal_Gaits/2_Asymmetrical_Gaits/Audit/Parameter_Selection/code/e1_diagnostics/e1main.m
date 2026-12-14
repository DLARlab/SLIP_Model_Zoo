function e1main(which)
% e1main: follow the tree's BG2 from its high-speed part down to BIP at sample points near the E1 curve.
% The main BG2 is defined by its part at the anchor speed vA (one orbit there, far from the low-speed orbits):
% it is carried at fixed speed vA from a built set to each sample (J, ll), then continued at fixed parameters
% toward speed 0. Its first speed-0 crossing is its BIP junction; g there says whether it leaves BIP pushing.
% which = "ll0p70", "ll0p80" or "ll1".
cfg = EventMapSettings(); o = cfg.speedTrack; vA = 0.5;
switch which
    case "ll0p70", set = '10_20_0p85_ll0p7'; route = {}; Js = [0.95 1.00 1.03 1.045 1.06 1.08];  ll = 0.70;
    case "ll0p80", set = '10_20_1_ll0p8';    route = {}; Js = [1.00 1.034 1.05 1.065 1.08 1.10]; ll = 0.80;
    case "ll1",    set = '10_20_1_ll0p8';    route = {[1.0; 1.0]}; Js = [1.10 1.16 1.20 1.24 1.30]; ll = 1.0;
end
[st, info] = Anchor(set, vA, o);
fprintf('anchor %s: BG2 %s, stored speed %.4f..%.4f, folds before vA %d, pulling cols before vA %d\n', ...
    set, info.bg2, info.vmin, info.vmax, info.folds, info.pulling);
fprintf('   stored junction col %d: E %.6f g %+.3e\n', info.jcol, info.jE, info.jg);
Show('anchor', st);
for r = 1:numel(route), st = Walk(st, route{r}, 0.01, o); Show('route', st); end
no = cfg.track.numOPTS; ro = cfg.track.runOptions; ro.AllowNegativeSpeed = true; ro.CoupletChangeGraceSteps = 10000;
ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 500;
out = struct('J', {}, 'll', {}, 'R', {}, 'E0', {}, 'g0', {}, 'gmin', {}, 'folds', {});
for J = Js
    st = Walk(st, [J; ll], 0.005, o);
    if abs(st.Para(3) - J) > 1e-9 || abs(st.Para(4) - ll) > 1e-9, fprintf('stop: could not reach J %.3f\n', J); break; end
    Show(sprintf('J %.3f', J), st);
    s2 = st; s2.speed = vA*1.04; s2 = TrackFixedSpeed_Quadruped_v2(s2, st.Para, o);
    t0 = tic;
    try
        [~, R] = evalc('NumericalContinuation1D_Quadruped_v2(s2.Z, st.Z, st.Para, 0.01, no, ro)');
    catch ME
        fprintf('   continuation failed: %s\n', ME.message); continue;
    end
    [E0, g0, gmin, folds] = Report(sprintf('J %.3f ll %.2f down from v %.2f', J, ll, vA), R, toc(t0));
    out(end+1) = struct('J', J, 'll', ll, 'R', R, 'E0', E0, 'g0', g0, 'gmin', gmin, 'folds', folds); %#ok<AGROW>
    save(sprintf('/private/tmp/claude-501/s/958974890817/scratchpad/e1main_%s.mat', which), 'out');
end
fprintf('\nsummary %s\n   J        E0          g0          min g before   folds before\n', which);
for k = 1:numel(out), fprintf('   %.3f  %.6f  %+.3e  %+.3e     %d\n', out(k).J, out(k).E0, out(k).g0, out(k).gmin, out(k).folds); end
end

function [st, info] = Anchor(set, vA, o)
cfg = EventMapSettings(); folder = fullfile(cfg.dataRoot, set);
io = detectImportOptions(fullfile(folder, 'bifurcation_tree_edges.csv'));
io = setvartype(io, {'parent', 'daughter', 'daughter_columns'}, 'string');
edges = readtable(fullfile(folder, 'bifurcation_tree_edges.csv'), io);
m = startsWith(edges.parent, 'C0/C0_BIP') & startsWith(edges.daughter, 'C2/C2_BG2');
bg2 = edges.daughter(m); jc = str2double(edges.daughter_columns(m));
b = load(fullfile(folder, bg2), 'results'); R = b.results; n = size(R, 2);
v = NaN(1, n); g = v; E = v;
for c = 1:n
    a = ContactAdmissibility(R(:,c)); mm = ContactMargins_Quadruped_v2(R(1:22,c), R(23:29,c));
    v(c) = a.meanSpeed; g(c) = mm.pull; E(c) = a.energy;
end
% walk away from the junction toward rising speed until vA
if jc < n && v(min(jc+5,n)) > v(jc), cols = jc:n; else, cols = jc:-1:1; end
k = find(v(cols) >= vA, 1);
if isempty(k), error('e1main:NoAnchor', 'BG2 never reaches speed %g', vA); end
part = cols(1:k); dv = diff(v(part));
info = struct('bg2', bg2, 'vmin', min(v), 'vmax', max(v), 'folds', nnz(dv(1:end-1).*dv(2:end) < 0), ...
    'pulling', nnz(g(part) < 0), 'jcol', jc, 'jE', E(jc), 'jg', g(jc));
seed = R(:, cols(k));
st = struct('Para', seed(23:29), 'Z', seed(1:22), 'speed', vA);
[st, t] = TrackFixedSpeed_Quadruped_v2(st, st.Para, o);
if ~strcmp(t.status, 'ok'), error('e1main:AnchorSolve', '%s', t.message); end
end

function [E0, g0, gmin, folds] = Report(tag, R, secs)
n = size(R,2); v = NaN(1,n); E = v; g = v;
for c = 1:n
    a = ContactAdmissibility(R(:,c)); m = ContactMargins_Quadruped_v2(R(1:22,c), R(23:29,c));
    v(c) = a.meanSpeed; E(c) = a.energy; g(c) = m.pull;
end
fprintf('\n%s: %d cols in %.0f s, speed %.5f..%.4f, E %.6f..%.6f, pulling cols %d\n', tag, n, secs, min(v), max(v), min(E), max(E), nnz(g < 0));
E0 = NaN; g0 = NaN; gmin = NaN; folds = 0;
zc = find(diff(sign(v)) ~= 0);
for c = zc
    t = v(c)/(v(c) - v(c+1));
    fprintf('   speed 0 between cols %d-%d: E %.6f, g %+.3e .. %+.3e (interp %+.3e)\n', c, c+1, E(c)+t*(E(c+1)-E(c)), g(c), g(c+1), g(c)+t*(g(c+1)-g(c)));
end
fc = [];
for c = 2:n-1
    if (v(c)-v(c-1))*(v(c+1)-v(c)) < 0, fc(end+1) = c; fprintf('   speed fold at col %d: speed %+.5f, E %.6f, g %+.3e\n', c, v(c), E(c), g(c)); end %#ok<AGROW>
end
if ~isempty(zc)
    c = zc(1); t = v(c)/(v(c) - v(c+1));
    E0 = E(c)+t*(E(c+1)-E(c)); g0 = g(c)+t*(g(c+1)-g(c)); gmin = min(g(1:c)); folds = nnz(fc < c);
end
for c = unique([1:25:n, n]), fprintf('   col %3d speed %+.5f E %.6f g %+.3e\n', c, v(c), E(c), g(c)); end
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
fprintf('%-10s J %.4f ll %.4f | v %.6g | g %+.3e leg %d ph %.3f | E %.6f | T %.6f\n', tag, st.Para(3), st.Para(4), m.meanSpeed, m.pull, m.pullLeg, m.phase, m.energy, st.Z(22));
end
