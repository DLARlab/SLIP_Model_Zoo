function j2trace(name, col, dirs)
% Follow an old J 2 C2 branch from columns col, col+1 with the build's C2 rules
% (search preset, no retraction required, no negative speed); report each end.
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
o = load([G 'C2/C2_' name '_10_20_2.mat']); R = o.results;
others = dir([G 'C2/C2_*_10_20_2.mat']); sig = struct();
for f = others.'
    t = load([G 'C2/' f.name]); sig.(erase(erase(f.name, '_10_20_2.mat'), 'C2_')) = OrbitSignature(t.results);
end
t = load([G 'C1/C1_BG2_10_20_2.mat']); sig.C1_BG = OrbitSignature(t.results);
t = load([G 'C0/C0_PKIP1_10_20_2.mat']); sig.PIP = OrbitSignature(t.results);
solver = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
lf = tempname; mkdir(lf); c = onCleanup(@() rmdir(lf,'s'));
ro = struct('PreserveSeedOrder',true,'DirectionCount',1,'MaxIterationsPerDirection',60,'ResetFigureOnStart',false,'ClearCommandWindow',false,'IlluSols',false,'DisplayCommandStatus',false,'DirectionPauseSeconds',0,'FailurePauseSeconds',0,'RadiusReductionPauseSeconds',0,'SaveTempSol',false,'LogFolder',lf,'AdmissibilityPreset','search','RequireRetraction',false,'AllowNegativeSpeed',false,'CoupletChangeGraceSteps',60);
fprintf('%s: old branch %d columns, seed columns %d-%d (speed %.4f)\n', name, size(R,2), col, col+1, ContactAdmissibility(R(:,col)).meanSpeed);
for d = dirs
    if d == 1, res = R(:, [col col+1]); else, res = R(:, [col+1 col]); end
    fl = "";
    while size(res,2) < 1500
        [pc, fl] = NumericalContinuation1D_Quadruped_v2(res(1:22,end-1), res(1:22,end), P, 0.05, solver, ro);
        res = [res(:,1:end-2), pc];
        if fl ~= "Maximum iteration count reached.", break; end
    end
    save(sprintf('%sj2/trace_%s_%d.mat', N, name, d), 'res', 'fl');
    a = ContactAdmissibility(res); m = Measures(res);
    s = sprintf('%s dir %d: %d cols, speed %.4f -> %.4f (range %.4f..%.4f), pulling %d, no retraction %d, end flag: %s\n', ...
        name, d, size(res,2), a.meanSpeed(1), a.meanSpeed(end), min(a.meanSpeed), max(a.meanSpeed), nnz(~a.push), nnz(~a.retract), fl);
    for q = ["gap", "hindSplit", "foreSplit"]
        v = m.(q); k = find(v(1:end-1).*v(2:end) < 0 & max(abs(v(1:end-1)), abs(v(2:end))) > 1e-7 & abs(v(1:end-1)) < 0.2, 3);
        s = [s sprintf('   %s crossings at columns %s (speeds %s)\n', q, mat2str(k), mat2str(round(a.meanSpeed(k), 4)))]; %#ok<AGROW>
    end
    se = OrbitSignature(res(:, end));
    for f = string(fieldnames(sig)).'
        s = [s sprintf('   end to %s: %.3g\n', f, min(vecnorm(sig.(f) - se)))]; %#ok<AGROW>
    end
    fprintf('%s', s);
end
end
function m = Measures(results)
period = results(22, :); timing = mod(results(14:21, :), period);
mid = @(leg) timing(2*leg-1, :) + mod(timing(2*leg, :) - timing(2*leg-1, :), period)/2;
w = @(p) p - round(p);
hind = exp(2i*pi*mid(1)./period) + exp(2i*pi*mid(3)./period); fore = exp(2i*pi*mid(2)./period) + exp(2i*pi*mid(4)./period);
m = struct('gap', angle(fore./hind)/(2*pi), 'hindSplit', w((mid(3) - mid(1))./period), 'foreSplit', w((mid(4) - mid(2))./period));
end
