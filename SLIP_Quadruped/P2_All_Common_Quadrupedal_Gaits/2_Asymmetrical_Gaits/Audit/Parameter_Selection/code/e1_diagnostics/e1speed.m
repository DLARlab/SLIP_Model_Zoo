function e1speed()
% e1speed: time 30 continuation steps of the tree's BG2 at (1.0, 0.80) from speed 0.3 under three settings.
cfg = EventMapSettings(); o = cfg.speedTrack; vA = 0.3;
s = load('/private/tmp/claude-501/s/958974890817/scratchpad/e1main_ll0p80.mat'); R = s.out(1).R;
v = NaN(1, size(R,2)); for c = 1:size(R,2), a = ContactAdmissibility(R(:,c)); v(c) = a.meanSpeed; end
k = find(v <= vA, 1); st = struct('Para', R(23:29,k), 'Z', R(1:22,k), 'speed', vA);
st = TrackFixedSpeed_Quadruped_v2(st, st.Para, o);
s2 = st; s2.speed = vA*1.04; s2 = TrackFixedSpeed_Quadruped_v2(s2, st.Para, o);
no = cfg.track.numOPTS;
cases = {'r0.02 none', 0.02, false; 'r0.02 control', 0.02, true; 'r0.01 none', 0.01, false; 'r0.03 none', 0.03, false};
for i = 1:size(cases,1)
    ro = cfg.track.runOptions; ro.AllowNegativeSpeed = true; ro.CoupletChangeGraceSteps = 10000;
    ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 30;
    if cases{i,3}, ro.Callbacks = struct('onControl', @() false); end
    t0 = tic; [~, Rc] = evalc('NumericalContinuation1D_Quadruped_v2(s2.Z, st.Z, st.Para, cases{i,2}, no, ro)'); t = toc(t0);
    a = ContactAdmissibility(Rc(:,end));
    L = dir(fullfile(ro.LogFolder, '*.log')); txt = fileread(fullfile(L(1).folder, L(1).name));
    fprintf('%-14s %3d cols  %6.1f s  %.2f s/col  end speed %.4f  log lines %d, "reduc" %d, "fail" %d\n', cases{i,1}, size(Rc,2), t, t/size(Rc,2), a.meanSpeed, ...
        numel(strfind(txt, newline)), numel(regexpi(txt, 'reduc')), numel(regexpi(txt, 'fail')));
end
end
