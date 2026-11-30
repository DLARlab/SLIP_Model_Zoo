function T = Check_LegacyStages()
%CHECK_LEGACYSTAGES New Floquet code against the legacy results of P2 Stages 02 and 90.
%   T = Check_LegacyStages recomputes, with FiniteDifferenceMethod_Quadruped_v2,
%   the multipliers at the three orbits (below / critical / above) stored by
%   the legacy analyses of
%     Stages/02_Pronking_to_B2                 (PK -> B2)
%     Stages/90_Separate_Standing_Bounding_to_BIP (standing bounding -> BIP)
%   and compares them with the legacy multipliers (8 nonzero ones, paired
%   one to one) and the extra multiplier next to the family tangent (the
%   one that crosses +1). Writes
%   0_Road_Map_v2_Canonical_Floquet/Bifurcation_Audit/legacy_stage_check.csv.
%   Evidence for retiring 3_Numerical_Continuation/2_Floquet_Analysis_v2.

    rootQ = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(rootQ, '1_Dynamic_Frameworks', 'v2'), fullfile(rootQ, '4_Solution_Management'), ...
        fullfile(rootQ, '3_Numerical_Continuation', '2_Floquet_Algorithm'));
    stages = fullfile(rootQ, 'P2_All_Common_Quadrupedal_Gaits', 'Stages');
    names = {'below', 'critical', 'above'};
    rows = cell(0, 9);

    % Stage 02: PK -> B2 (legacy multipliers in multipliers.csv, full 12x12 matrix)
    folder = fullfile(stages, '02_Pronking_to_B2', 'Bifurcation_Analysis');
    S = load(fullfile(folder, 'inputs.mat'), 'solutions', 'Para');
    L = readtable(fullfile(folder, 'multipliers.csv'), 'TextType', 'char');
    for k = 1:3
        m = L(strcmp(L.point, names{k}) & strcmp(L.matrix, 'full12'), :);
        legacy = complex(m.real, m.imaginary);
        rows(end + 1, :) = Compare('02 PK->B2', names{k}, S.solutions(:, k), S.Para, legacy); %#ok<AGROW>
    end

    % Stage 90: standing bounding -> BIP (legacy 12x12 Floquet matrices)
    folder = fullfile(stages, '90_Separate_Standing_Bounding_to_BIP', 'Bifurcation_Analysis');
    B = load(fullfile(folder, 'BIP_Standing_Parent_Local.mat'), 'floquetMatrices', 'floquetParentApexResults');
    for k = 1:3
        legacy = eig(B.floquetMatrices(:, :, k));
        Z = B.floquetParentApexResults(:, k);
        rows(end + 1, :) = Compare('90 BS->BIP', names{k}, Z(1:22), Z(23:29), legacy); %#ok<AGROW>
    end

    T = cell2table(rows, 'VariableNames', {'stage', 'point', 'dx0', 'accepted', 'max_pair_difference', ...
        'extra_new', 'extra_legacy', 'extra_difference', 'multipliers_new'});
    out = fullfile(rootQ, 'P2_All_Common_Quadrupedal_Gaits', '0_Road_Map_v2_Canonical_Floquet', ...
        'Bifurcation_Audit', 'legacy_stage_check.csv');
    writetable(T, out);
    disp(T(:, 1:8));
    for s = {'02 PK->B2', '90 BS->BIP'}
        e = T.extra_new(strcmp(T.stage, s{1}));
        fprintf('%s: extra multiplier %.10f -> %.10f -> %.10f (crosses +1: %d)\n', s{1}, e, ...
            e(1) < 1 && e(3) > 1);
    end
    fprintf('Largest paired difference new vs legacy: %.2e\n', max(T.max_pair_difference));
end

function row = Compare(stage, point, Z, Para, legacy)
    % 8 nonzero legacy multipliers vs the 8 of the new FDM, paired one to one
    legacy = legacy(:);
    [~, order] = sort(abs(legacy), 'descend');
    legacy = legacy(order(1:8));
    [~, lambda] = FiniteDifferenceMethod_Quadruped_v2(Z(:), Para(:));
    if isempty(lambda)
        row = {stage, point, Z(1), false, NaN, NaN, Extra(legacy), NaN, ''};
        return;
    end
    D = abs(lambda(:) - legacy.');
    pairs = matchpairs(D, 1e6);
    pairDifference = max(D(sub2ind(size(D), pairs(:, 1), pairs(:, 2))));
    extraNew = Extra(lambda(:));
    extraLegacy = Extra(legacy);
    row = {stage, point, Z(1), true, pairDifference, extraNew, extraLegacy, abs(extraNew - extraLegacy), ...
        strjoin(arrayfun(@(z) sprintf('%.6g%+.6gi', real(z), imag(z)), lambda(:).', 'UniformOutput', false), ' ')};
end

function e = Extra(lambda)
    % the multiplier next to the family tangent: second closest to +1
    [~, order] = sort(abs(lambda - 1));
    e = real(lambda(order(2)));
end
