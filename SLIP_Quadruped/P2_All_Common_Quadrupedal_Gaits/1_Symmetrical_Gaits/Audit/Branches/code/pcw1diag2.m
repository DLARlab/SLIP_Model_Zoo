function pcw1diag2()
R2 = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_0p85_ll0p7/S1/PC_10_20_0p85_ll0p7.mat';
R1 = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_0p85_ll0p65/S1/PC_10_20_0p85_ll0p65.mat';
a = load(R2); b = load(R1);
solver = optimset('Algorithm','levenberg-marquardt','Display','off','TolFun',1e-12,'TolX',1e-12,'MaxIter',400,'MaxFunEvals',20000);
idx = 50; X1 = a.results(1:22, idx); P = a.results(23:29, idx);
X2 = SeedAtRadius_Quadruped_v2(struct('X', X1, 'Para', P, 'results', a.results, 'index', idx), 0.05, solver);
[X1c, X2c, Pc] = ParameterInterimSearch_Quadruped_v2(X1, X2, P, 'll', 0.65, solver, struct('Steps', 10));
V = b.results(1:22, :);
% exact polyline distance (2-norm and inf-norm) to the stored set1 pace
best = inf; bestSeg = 0; bestFrac = 0;
for j = 1:size(V,2)-1
    e = V(:,j+1) - V(:,j); f = max(0, min(1, ((X1c - V(:,j)).' * e) / (e.' * e)));
    d = norm(X1c - V(:,j) - f*e, inf); if d < best, best = d; bestSeg = j; bestFrac = f; end
end
fprintf('polyline inf-distance %.3e at segment %d-%d fraction %.2f (speeds %.4f-%.4f), segment length %.3e\n', best, bestSeg, bestSeg+1, bestFrac, b.speeds(bestSeg), b.speeds(bestSeg+1), norm(V(:,bestSeg+1)-V(:,bestSeg), inf));
% the carried pair distance and seed-at-radius at smaller radii
fprintf('carried pair distance (SeedStateDistance) %.4f\n', SeedStateDistance_Quadruped_v2(X1c, X2c));
for r = [0.02 0.01]
    try
        [Y2, info] = SeedAtRadius_Quadruped_v2(struct('X', X1c, 'Para', Pc, 'results', [X1c; Pc], 'index', 1), r, solver);
        [~, lab, ~, ~, in] = Gait_Identification([Y2; Pc]);
        fprintf('radius %.2f: found X2 (%s, speed %.4f, T %.4f)\n', r, lab, in.meanSpeed, Y2(22));
    catch ME
        fprintf('radius %.2f: %s\n', r, ME.message);
    end
end
% Floquet-free look: are there two PC-W orbits near speed 0.42 at ll 0.65? Compare T(speed) of stored branch.
near = find(abs(b.speeds - 0.42) < 0.06);
fprintf('stored set1 near 0.42: speeds %s\n   T %s\n', mat2str(b.speeds(near), 4), mat2str(V(22, near), 5));
[~, ~, ~, ~, in] = Gait_Identification([X1c; Pc]); fprintf('carried: speed %.4f T %.5f duty %s\n', in.meanSpeed, X1c(22), mat2str(in.duty, 4));
[~, ~, ~, ~, in] = Gait_Identification(b.results(:, near(1))); fprintf('stored col %d: duty %s\n', near(1), mat2str(in.duty, 4));
end
