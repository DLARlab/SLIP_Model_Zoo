function p5a_pctl()
% Does the stored tölt branch pass through the pace branch at the pace +1 crossings?
% Uses swap-invariant features (lower bound on the orbit distance), calibrated on
% sets 1 and 2 where PC -> TL is certified.
root = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits';
cases = {
    '10_20_0p85_ll0p65', [118 119; 194 195]
    '10_20_0p85_ll0p7',  [107 108; 177 178]
    '10_20_1_ll0p8',     [93 94; 151 152]
    };
for c = 1:size(cases, 1)
    set = cases{c, 1};
    PC = load(fullfile(root, set, 'S1', ['PC_' set '.mat']));
    TL = load(fullfile(root, set, 'S1', ['TL_' set '.mat']));
    ftl = Features(TL.results);
    for j = 1:size(cases{c, 2}, 1)
        cols = cases{c, 2}(j, :);
        for col = cols
            f = Features(PC.results(:, col));
            d = vecnorm(ftl - f);
            [dmin, k] = min(d);
            fprintf('%s PC col %d (dx %.4f): nearest TL col %d (dx %.4f), feature distance %.3g\n', ...
                set, col, PC.results(1, col), k, TL.results(1, k), dmin);
        end
    end
end
end

function f = Features(x)
% Leg-swap and sign invariant features of stored columns.
pair = @(a, b) [min(x(a,:), x(b,:)); max(x(a,:), x(b,:))];
f = [x(1:3,:); abs(x(4:5,:)); x(22,:); ...
    pair(6, 10); pair(7, 11); pair(8, 12); pair(9, 13); ...
    pair(14, 18); pair(15, 19); pair(16, 20); pair(17, 21)];
end
