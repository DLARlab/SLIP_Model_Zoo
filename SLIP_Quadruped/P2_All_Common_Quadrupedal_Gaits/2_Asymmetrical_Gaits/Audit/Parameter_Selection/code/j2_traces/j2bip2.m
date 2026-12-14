function j2bip2()
% J 2: follow BIP (pushing arc) both ways with pulling allowed, and the in-place
% family through BG2's zero-speed orbit; do they meet?
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
P = [10;20;2;1;0;0.5;1];
n = load('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/Audit/Parameter_Selection/bounding_in_place_orbits.mat', 'BIP_10_20_2_ll1');
C = n.BIP_10_20_2_ll1; aC = ContactAdmissibility(C);
fprintf('BIP arc: E from %.4f (col 1) to %.4f (col end); E range %.4f..%.4f\n', aC.energy(1), aC.energy(end), min(aC.energy), max(aC.energy));
d = load([N 'j2/bg2_down.mat']); R = d.res; a = ContactAdmissibility(R); [~, z] = min(abs(a.meanSpeed)); Z = R(:, z);
solver = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
lf = tempname; mkdir(lf); c = onCleanup(@() rmdir(lf,'s'));
ro = struct('PreserveSeedOrder',true,'DirectionCount',1,'MaxIterationsPerDirection',60,'ResetFigureOnStart',false,'ClearCommandWindow',false,'IlluSols',false,'DisplayCommandStatus',false,'DirectionPauseSeconds',0,'FailurePauseSeconds',0,'RadiusReductionPauseSeconds',0,'SaveTempSol',false,'LogFolder',lf,'AdmissibilityPreset','search','RequireRetraction',false,'AllowNegativeSpeed',true,'CoupletChangeGraceSteps',60);
sZ = OrbitSignature(Z); sC = OrbitSignature(C);
out = struct();
out.bipLow = Follow(C(:,[2 1]), P, solver, ro, 'BIP from col 1', sZ, sC, 0.01);
out.bipHigh = Follow(C(:,[end-1 end]), P, solver, ro, 'BIP from last col', sZ, sC, 0.01);
X1 = Z(1:22); E1 = ContactAdmissibility(Z).energy;
X2 = fsolve(@(q) InPlace(q, P, E1 + 1e-3), X1, solver);
fprintf('in-place seed: residual %.2g, speed %.2g\n', norm(InPlace(X2, P, E1 + 1e-3), inf), ContactAdmissibility([X2; P]).meanSpeed);
out.zUp = Follow([[X1; P], [X2; P]], P, solver, ro, 'in place through Z, E up', sZ, sC, 0.01);
out.zDown = Follow([[X2; P], [X1; P]], P, solver, ro, 'in place through Z, E down', sZ, sC, 0.01);
save([N 'j2/bip_traces.mat'], '-struct', 'out');
end
function res = Follow(seed, P, solver, ro, name, sZ, sC, radius)
res = seed;
for n = 1:8
    [pc, fl] = NumericalContinuation1D_Quadruped_v2(res(1:22,end-1), res(1:22,end), P, radius, solver, ro);
    res = [res(:,1:end-2), pc]; ad = ContactAdmissibility(res(:,end));
    fprintf('%s | %d cols | E %.4f T %.4f speed %.2g push %d | %s\n', name, size(res,2), ad.energy, res(22,end), ad.meanSpeed, ad.push, fl);
    if fl ~= "Maximum iteration count reached.", break; end
end
ad = ContactAdmissibility(res); s = OrbitSignature(res);
[dz, kz] = min(vecnorm(s - sZ)); dC = min(pdist2(s.', sC.'), [], 2);
fprintf('%s: %d cols, E %.4f..%.4f, T %.4f..%.4f, |speed| max %.2g, pulling %d | nearest to BG2 zero-speed orbit: col %d distance %.3g | farthest from BIP arc %.3g\n', ...
    name, size(res,2), min(ad.energy), max(ad.energy), min(res(22,:)), max(res(22,:)), max(abs(ad.meanSpeed)), nnz(~ad.push), kz, dz, max(dC));
end
function r = InPlace(z, P, E)
r = [reshape(Quadrupedal_ZeroFun_v2(z, P, 'skipSolve'), [], 1); ContactAdmissibility([z; P]).meanSpeed; ContactAdmissibility([z; P]).energy - E];
end
