function e1branch(which)
% e1branch: the BG2 families through the two low-speed orbits near BIP, continued at fixed parameters.
% which = "ll0p80" (orbits A and B at J 1.034 and 1.065) or "ll1" (curve branch and 11a.1 branch at J 1.16 and 1.20).
here = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Event_Maps/J_ll';
cfg = EventMapSettings(); o = cfg.speedTrack; vlow = 0.000625;
orbits = {};
if which == "ll0p80"
    a = load(fullfile(here, 'E1_path_ll0p70.mat')); A = a.result.lo.state;
    b = load(fullfile(here, 'E1_path_ll0p80.mat')); B = b.result.lo.state;
    A = Lower(A, [0.005 0.0025 0.00125 vlow], o); A = Walk(A, [1.034; 0.80], 0.005, o);
    P = B.Para; P(3:4) = [1.034; 0.80]; B = TrackFixedSpeed_Quadruped_v2(B, P, o); B = Lower(B, [0.005 0.0025 0.00125 vlow], o);
    orbits(end+1,:) = {'A J1.034', A}; orbits(end+1,:) = {'B J1.034', B};
    orbits(end+1,:) = {'A J1.065', Walk(A, [1.065; 0.80], 0.005, o)}; orbits(end+1,:) = {'B J1.065', Walk(B, [1.065; 0.80], 0.005, o)};
else
    c = load(fullfile(here, 'E1_curve_up.mat')); Q = c.curve.ends(12).lo.state;      % the curve's branch, ll 0.983
    Q = Walk(Q, [1.16; 1.0], 0.005, o);
    s = E1StartState('10_20_1_ll0p8');                                                % the 11a.1 branch, as e1piece reached it
    for ll = 0.82:0.02:1.0, P = s.Para; P(4) = round(ll*100)/100; s = TrackFixedSpeed_Quadruped_v2(s, P, o); end
    for J = 1.02:0.02:1.16, P = s.Para; P(3) = J; s = TrackFixedSpeed_Quadruped_v2(s, P, o); end
    S = Lower(s, [0.005 0.0025 0.00125 vlow], o);
    orbits(end+1,:) = {'curve J1.16', Q}; orbits(end+1,:) = {'11a.1 J1.16', S};
    orbits(end+1,:) = {'curve J1.20', Walk(Q, [1.20; 1.0], 0.005, o)}; orbits(end+1,:) = {'11a.1 J1.20', Walk(S, [1.20; 1.0], 0.005, o)};
end
for k = 1:size(orbits,1), Show(orbits{k,1}, orbits{k,2}); end
for i = 1:2:size(orbits,1)
    fprintf('    |dZ| %s vs %s = %.3e\n', orbits{i,1}, orbits{i+1,1}, norm(orbits{i,2}.Z(1:21) - orbits{i+1,2}.Z(1:21)));
end
no = cfg.track.numOPTS; ro = cfg.track.runOptions; ro.AllowNegativeSpeed = true; ro.LogFolder = tempname; mkdir(ro.LogFolder);
fams = struct();
for k = 1:size(orbits,1)
    st = orbits{k,2}; z1 = st.Z;
    s2 = st; s2.speed = st.speed*1.5; s2 = TrackFixedSpeed_Quadruped_v2(s2, st.Para, o); z2 = s2.Z;
    for dir = ["down", "up"]
        ro.MaxIterationsPerDirection = 160; radius = 0.01;
        if dir == "down", za = z2; zb = z1; else, za = z1; zb = z2; radius = 0.03; end
        try
            [~, R] = evalc('NumericalContinuation1D_Quadruped_v2(za, zb, st.Para, radius, no, ro)');
        catch ME
            fprintf('%s %s: continuation failed: %s\n', orbits{k,1}, dir, ME.message); continue;
        end
        Report(sprintf('%s %s', orbits{k,1}, dir), R);
        fams.(matlab.lang.makeValidName(sprintf('%s_%s', orbits{k,1}, dir))) = R;
    end
end
save(sprintf('/private/tmp/claude-501/s/958974890817/scratchpad/e1branch_%s.mat', which), 'fams', 'orbits');
end

function Report(tag, R)
n = size(R,2); v = NaN(1,n); E = v; g = v;
for c = 1:n
    a = ContactAdmissibility(R(:,c)); m = ContactMargins_Quadruped_v2(R(1:22,c), R(23:29,c));
    v(c) = a.meanSpeed; E(c) = a.energy; g(c) = m.pull;
end
fprintf('\n%s: %d cols, speed %.5f..%.4f, E %.6f..%.6f, pulling cols %d\n', tag, n, min(v), max(v), min(E), max(E), nnz(g < 0));
for c = find(diff(sign(v)) ~= 0)
    t = v(c)/(v(c) - v(c+1));
    fprintf('   speed 0 between cols %d-%d: E %.6f, g %+.3e .. %+.3e (interp %+.3e)\n', c, c+1, E(c)+t*(E(c+1)-E(c)), g(c), g(c+1), g(c)+t*(g(c+1)-g(c)));
end
for c = 2:n-1
    if (v(c)-v(c-1))*(v(c+1)-v(c)) < 0, fprintf('   speed fold at col %d: speed %+.5f, E %.6f, g %+.3e\n', c, v(c), E(c), g(c)); end
end
for c = unique([1:10:n, n]), fprintf('   col %3d speed %+.5f E %.6f g %+.3e\n', c, v(c), E(c), g(c)); end
end

function st = Lower(st, speeds, o)
for v = speeds, st.speed = v; [st2, i] = TrackFixedSpeed_Quadruped_v2(st, st.Para, o); if ~strcmp(i.status,'ok'), fprintf('lower to %g failed\n', v); return; end, st = st2; end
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
fprintf('%-14s J %.4f ll %.4f | v %.6g | g %+.3e leg %d ph %.3f | E %.6f | T %.6f\n', tag, st.Para(3), st.Para(4), m.meanSpeed, m.pull, m.pullLeg, m.phase, m.energy, st.Z(22));
end
