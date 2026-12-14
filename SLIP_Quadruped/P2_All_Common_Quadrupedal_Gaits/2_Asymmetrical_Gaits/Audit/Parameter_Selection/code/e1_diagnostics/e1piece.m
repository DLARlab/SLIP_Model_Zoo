function e1piece()
% Is the speed-0.01 BG2 orbit on the main BG2 (reaching high speed) or on a bubble back to BIP?
cfg = EventMapSettings(); J_ll = cfg.outFolder; out = {};
for p = ["ll0p65", "ll0p70", "ll0p80"]
    r = load(fullfile(J_ll, "E1_path_" + p + ".mat")); out(end+1, :) = {char(p), r.result.lo.state}; %#ok<AGROW>
end
s = E1StartState('10_20_1_ll0p8');
for ll = 0.82:0.02:1.0, P = s.Para; P(4) = round(ll*100)/100; [~, s] = E1Evaluate(s, P); end
for J = [1.0 1.1 1.2 1.22 1.23]
    P = s.Para; P(3) = J; [~, s, i] = E1Evaluate(s, P); out(end+1, :) = {sprintf('ll1 J%.2f %s', J, i.status), s}; %#ok<AGROW>
end
o = cfg.track.numOPTS; ro = cfg.track.runOptions; ro.LogFolder = tempname; mkdir(ro.LogFolder); ro.MaxIterationsPerDirection = 400;
for k = 1:size(out, 1)
    s = out{k, 2}; R = [];
    for v2 = [0.011 0.0105 0.0102]
        z2 = fsolve(@(z) Res(z, s.Para, v2), s.Z, o);
        try, [~, R] = evalc('NumericalContinuation1D_Quadruped_v2(s.Z, z2, s.Para, 0.05, o, ro)'); break; catch ME, fprintf('%s: seed %.4f failed: %s\n', out{k,1}, v2, ME.message); end
    end
    if isempty(R), continue; end
    A = ContactAdmissibility(R); v = A.meanSpeed; [vm, km] = max(v);
    back = find(v(km:end) < 0.005, 1); if isempty(back), back = NaN; else, back = back + km - 1; end
    pushing = find(A.push, 1);
    fprintf('%-16s J %.4f ll %.2f: %d cols, max speed %.3f (col %d), back below 0.005 at col %g, last speed %.3f, first pushing col %g, pulling cols %d\n', ...
        out{k, 1}, s.Para(3), s.Para(4), size(R, 2), vm, km, back, v(end), pushing, nnz(~A.push));
end
end
function r = Res(z, P, v)
c = ContactAdmissibility([z; P]); r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); c.meanSpeed - v];
end
