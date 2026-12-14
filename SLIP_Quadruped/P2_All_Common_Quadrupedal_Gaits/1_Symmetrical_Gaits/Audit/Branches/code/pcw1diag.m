function pcw1diag()
R2 = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_0p85_ll0p7/S1/PC_10_20_0p85_ll0p7.mat';
R1 = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_0p85_ll0p65/S1/PC_10_20_0p85_ll0p65.mat';
a = load(R2); b = load(R1);
solver = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
w = find(a.labels == "PC-W"); [~, k] = min(abs(a.speeds(w) - 0.4)); idx = w(k);
fprintf('set2 seed col %d label %s speed %.4f\n', idx, a.labels(idx), a.speeds(idx));
X1 = a.results(1:22, idx); P = a.results(23:29, idx);
X2 = SeedAtRadius_Quadruped_v2(struct('X', X1, 'Para', P, 'results', a.results, 'index', idx), 0.05, solver);
[X1c, X2c, Pc] = ParameterInterimSearch_Quadruped_v2(X1, X2, P, 'll', 0.65, solver, struct('Steps', 10));
fprintf('carried P %s\n', mat2str(Pc(:).'));
[~, lab, ~, ~, in] = Gait_Identification([X1c; Pc]);
fprintf('carried X1: %s speed %.4f T %.4f resid %.1e\n', lab, in.meanSpeed, X1c(22), norm(Quadrupedal_ZeroFun_v2(X1c.', Pc(:).', 'skipSolve'), inf));
[Xcan, sec] = PoincareSectionRegulation([X1c; Pc(:)]); Xcan(1:22) = EventTimingRegulation(Xcan(1:22));
fprintf('canonical status %s\n', sec.status);
V = b.results(1:22, :);
for Z = {X1c, Xcan(1:22)}
    d = vecnorm(V - Z{1}, inf, 1); [dm, j] = min(d);
    fprintf('  nearest stored set1 column %d (%s, speed %.4f): inf-dist %.3e; T %.4f vs %.4f\n', j, b.labels(j), b.speeds(j), dm, Z{1}(22), V(22, j));
end
% stored set1 speeds near 0.4
near = find(abs(b.speeds - 0.4) < 0.05);
fprintf('set1 stored columns near speed 0.4: %s labels %s\n', mat2str(near), strjoin(unique(b.labels(near)), ','));
% also the set-2 seed against the set-2 branch's own set1 counterpart: compare dx,y,T
fprintf('carried X1 rows 1:5 %s, T %.5f\n', mat2str(X1c(1:5).', 5), X1c(22));
j = near(1); fprintf('set1 col %d rows 1:5 %s, T %.5f\n', j, mat2str(V(1:5, j).', 5), V(22, j));
end
