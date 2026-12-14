function p2diag()
B = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
s = load([B 'Pace_10_20_2.mat']); P = s.results;
[H, hi] = RenameLegs(P, 'hind'); [F, fi] = RenameLegs(P, 'fore');
d = vecnorm(H(1:22,:) - F(1:22,:), inf, 1);
bad = find(d > 1e-8);
fprintf('pace hind vs fore: %d of %d columns > 1e-8\n', numel(bad), size(P,2));
for j = bad(:).'
    [~, a, ~, ~, in] = Gait_Identification(P(:, j));
    [~, k] = max(abs(H(1:22,j) - F(1:22,j)));
    fprintf('  col %d %s d %.2e (row %d) symDef %.1e pairDef %.1e | status %s/%s | resid H %.1e F %.1e | T %.4f | dT %.1e\n', j, a, d(j), k, in.symmetryDefect, in.pairDefect, hi(j).poincareStatus, fi(j).poincareStatus, hi(j).residualAfter, fi(j).residualAfter, P(22,j), H(22,j)-F(22,j));
end
% the random sample of CheckSymmetryTools
files = dir(fullfile(B, '**', '*.mat'));
paths = sort(fullfile(string({files.folder}), string({files.name})));
br = cell(1, numel(paths)); src = cell(1, numel(paths));
for k = 1:numel(paths), t = load(paths(k), 'results'); br{k} = t.results; src{k} = repmat(k, 1, size(t.results, 2)); end
pool = [br{:}]; srcAll = [src{:}]; colAll = cell2mat(cellfun(@(x) 1:size(x,2), br, 'UniformOutput', false));
rng(2); pick = randperm(size(pool, 2), 100);
for j = 1:100
    X = pool(:, pick(j)); [~, a, ~, ~, in] = Gait_Identification(X);
    cls = "symmetric"; if startsWith(a, "PC"), cls = "PC"; elseif startsWith(a, "TR"), cls = "TR"; end
    [Y, pi] = SymmetricPolish(X, cls);
    if strcmp(pi.status, 'polished')
        z = X(1:22); r = Quadrupedal_ZeroFun_v2(z.', X(23:29).', 'skipSolve');
        fprintf('  sample %d: %s col %d %s cls %s | resid %.1e constr %.1e -> change %.2e | symDef %.1e pairDef %.1e | v %.3f\n', j, erase(paths(srcAll(pick(j))), [pwd '/' B]), colAll(pick(j)), a, cls, pi.residualBefore, pi.constraintBefore, pi.changeNorm, in.symmetryDefect, in.pairDefect, in.meanSpeed);
        if pi.changeNorm > 1e-8
            [~, k] = max(abs(Y(1:22) - X(1:22)));
            fprintf('     largest change in row %d: %.3e -> %.3e\n', k, X(k), Y(k));
            % singular values of the augmented Jacobian
            J = AugJac(X, cls); sv = svd(J); fprintf('     singular values (smallest 4 of %d): %s, largest %.2e\n', numel(sv), mat2str(sv(end-3:end).', 3), sv(1));
        end
    end
end
end
function J = AugJac(X, cls)
pairs = [18 14 .5; 19 15 .5; 20 16 .5; 21 17 .5];
if cls == "PC", pairs = [pairs; 16 14 0; 17 15 0]; elseif cls == "TR", pairs = [pairs; 20 14 0; 21 15 0]; end
z = X(1:22); p = X(23:29); f = @(z) [reshape(Quadrupedal_ZeroFun_v2(z.', p.', 'skipSolve'), [], 1); 0.5 - mod(0.5 - (z(pairs(:,1)) - z(pairs(:,2)) - pairs(:,3)*z(22))/z(22), 1)];
f0 = f(z); J = zeros(numel(f0), 22);
for i = 1:22, h = 1e-7*max(1, abs(z(i))); a = z; a(i) = a(i) + h; b = z; b(i) = b(i) - h; J(:, i) = (f(a) - f(b))/(2*h); end
end
