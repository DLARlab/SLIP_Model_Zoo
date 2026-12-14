function p5a_pipc()
% Do the moving rays from the pace in place lie on the stored moving pace?
% Swap-invariant features (as p5a_pctl) of each ray column against every column of S1/PC.
% Read-only scratch check for Phase 5a.
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
sets = {'10_20_0p85_ll0p65', '10_20_0p85_ll0p7', '10_20_1_ll0p8', '10_20_2'};
for s = 1:numel(sets)
    set = sets{s};
    PC = load(fullfile(root, set, 'S1', ['PC_' set '.mat']));
    fpc = Features(PC.results);
    [~, lo] = min(abs(PC.results(1, :)));
    fprintf('\n%s: stored PC has %d columns, slowest column %d at dx %.4g, apex y %.4f, T %.4f\n', ...
        set, size(PC.results, 2), lo, PC.results(1, lo), PC.results(2, lo), PC.results(22, lo));
    listing = [dir(fullfile(root, set, 'S0', '_Rays', ['PC-W_' set '*.mat'])); ...
        dir(fullfile(root, set, 'S0', '_Rays', ['PC_' set '*.mat']))];
    for k = 1:numel(listing)
        D = load(fullfile(listing(k).folder, listing(k).name), 'results', 'ray');
        r = D.results;
        moving = abs(r(1, :)) > 0.005;
        d = nan(1, size(r, 2));
        moving = moving & abs(r(1, :)) >= min(abs(PC.results(1, :)));
        for j = find(moving)
            d(j) = PolylineDistance(fpc, Features(r(:, j)));
        end
        fprintf('  %-28s crossing %3d-%3d | %2d moving columns | dx [%.4f %.4f] | y [%.4f %.4f] | polyline feature distance to PC median %.3g, max %.3g\n', ...
            listing(k).name, D.ray.columns, nnz(moving), min(r(1, :)), max(r(1, :)), ...
            min(r(2, :)), max(r(2, :)), median(d, 'omitnan'), max(d, [], 'omitnan'));
    end
end
end

function d = PolylineDistance(F, f)
% Distance from point f to the polyline through the columns of F.
A = F(:, 1:end-1); B = F(:, 2:end); V = B - A;
t = sum((f - A) .* V, 1) ./ max(sum(V .^ 2, 1), eps);
t = min(max(t, 0), 1);
d = min(vecnorm(A + V .* t - f));
end

function f = Features(x)
% Leg-swap and sign invariant features of stored columns.
pair = @(a, b) [min(x(a,:), x(b,:)); max(x(a,:), x(b,:))];
f = [x(1:3,:); abs(x(4:5,:)); x(22,:); ...
    pair(6, 10); pair(7, 11); pair(8, 12); pair(9, 13); ...
    pair(14, 18); pair(15, 19); pair(16, 20); pair(17, 21)];
end
