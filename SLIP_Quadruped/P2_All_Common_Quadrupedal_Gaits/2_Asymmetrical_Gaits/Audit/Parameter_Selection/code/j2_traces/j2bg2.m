function j2bg2()
% Does BG2 at (10,20,2,1), continued below its push boundary with pulling allowed, reach BIP?
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
b = load([G 'Audit/Parameter_Selection/bounding_in_place_orbits.mat'], 'BIP_10_20_2_ll1'); B = b.BIP_10_20_2_ll1;
a = ContactAdmissibility(B); f = arrayfun(@(k) norm(Quadrupedal_ZeroFun_v2(B(1:22,k),P,'skipSolve'),inf), 1:size(B,2));
fprintf('BIP: %d cols, E %.4f..%.4f, T %.4f..%.4f, push %d, max residual %.2g, speed max %.2g\n', size(B,2), min(a.energy), max(a.energy), min(B(22,:)), max(B(22,:)), nnz(a.push), max(f), max(abs(a.meanSpeed)));
% September branch: zero-speed column
s = load('P2_All_Common_Quadrupedal_Gaits/B2_10_20_2_G.mat'); S = s.results; as = ContactAdmissibility(S);
[~, z] = min(abs(as.meanSpeed(200:760))); z = z + 199;
fprintf('B2_10_20_2_G col %d: speed %.2g E %.4f T %.4f push %d residual %.2g\n', z, as.meanSpeed(z), as.energy(z), S(22,z), as.push(z), norm(Quadrupedal_ZeroFun_v2(S(1:22,z),P,'skipSolve'),inf));
sgB = OrbitSignature(B); sgS = OrbitSignature(S(:,z)); d = vecnorm(sgB - sgS); [dm, k] = min(d);
fprintf('  nearest BIP column %d at signature distance %.3g (BIP E %.4f T %.4f)\n', k, dm, a.energy(k), B(22,k));
% Repository continuation from BG2's low end, pulling allowed, down to speed 0
r = load([G 'C2/C2_BG2_10_20_2.mat']); R = r.results; ar = ContactAdmissibility(R(:,1:3));
fprintf('stored C2_BG2 at J 2: col 1 speed %.4f push %d\n', ar.meanSpeed(1), ar.push(1));
solver = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
lf = tempname; mkdir(lf); c = onCleanup(@() rmdir(lf,'s'));
ro = struct('PreserveSeedOrder',true,'DirectionCount',1,'MaxIterationsPerDirection',60,'ResetFigureOnStart',false,'ClearCommandWindow',false,'IlluSols',false,'DisplayCommandStatus',false,'DirectionPauseSeconds',0,'FailurePauseSeconds',0,'RadiusReductionPauseSeconds',0,'SaveTempSol',false,'LogFolder',lf,'AdmissibilityPreset','search','RequireRetraction',false,'AllowNegativeSpeed',true,'CoupletChangeGraceSteps',60);
res = R(:, [2 1]);
for n = 1:30
    [pc, fl] = NumericalContinuation1D_Quadruped_v2(res(1:22,end-1), res(1:22,end), P, 0.05, solver, ro);
    res = [res(:,1:end-2), pc]; ad = ContactAdmissibility(res(:,end));
    fprintf('%d cols | speed %.4f E %.4f T %.4f push %d | %s\n', size(res,2), ad.meanSpeed, ad.energy, res(22,end), ad.push, fl);
    save([N 'j2/bg2_down.mat'], 'res');
    if fl ~= "Maximum iteration count reached." || any(ContactAdmissibility(res).meanSpeed < -0.05), break; end
end
ad = ContactAdmissibility(res); [~, z] = min(abs(ad.meanSpeed));
d = vecnorm(sgB - OrbitSignature(res(:,z))); [dm, k] = min(d);
fprintf('zero speed at col %d: E %.4f T %.4f push %d | nearest BIP col %d distance %.3g\n', z, ad.energy(z), res(22,z), ad.push(z), k, dm);
fprintf('pulling columns %d of %d; speed range %.4f..%.4f\n', nnz(~ad.push), size(res,2), min(ad.meanSpeed), max(ad.meanSpeed));
end
