function T = Test_Floquet_v2()
%TEST_FLOQUET_V2 Phase-2 validation of FiniteDifferenceMethod_Quadruped_v2.
%   T = Test_Floquet_v2() runs V2.1-V2.3 of BUILD_PLAN_Poincare_Floquet_v2.md
%   and returns a table (ID, Pass, Value, Limit, Note):
%     V2.1  8 physical multipliers agree with the legacy spectra stored in
%           2_Floquet_Analysis_v2/reference_data/viewer_datasets (the note
%           lists this code's level-to-level change as its error estimate)
%     V2.2  the same orbit written at two different apexes has the same
%           multipliers (B2, H2_L)
%     V2.3  rank(M12) = 8 with a clear singular-value gap at flight and
%           stance apexes

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), fullfile(root,'4_Solution_Management'), ...
        fullfile(root,'3_Numerical_Continuation','2_Floquet_Algorithm'));
    rows = cell(0,5);
    [rows(end+1,:), gaps1, secs] = V21_LegacyParity(root);
    [rows(end+1,:), gaps2] = V22_ApexInvariance(root);
    gaps = [gaps1, gaps2];
    rows(end+1,:) = {'V2.3 rank-8 gap', all(gaps <= 1e-3), max(gaps), 1e-3, ...
        sprintf('%d matrices; %.1f s per FDM point', numel(gaps), secs)};
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    disp(T)
    fprintf('Phase 2: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

%% V2.1 Parity with stored legacy spectra
function [row, gaps, secs] = V21_LegacyParity(root)
    folder = fullfile(root,'3_Numerical_Continuation','2_Floquet_Analysis_v2','reference_data','viewer_datasets');
    files = {'BD1_20_2_FG_floquet.mat', 'PK_20_2_floquet.mat'};
    worst = 0; gaps = []; notes = strings(0); t = 0; count = 0;
    for f = 1:numel(files)
        S = load(fullfile(folder, files{f}), 'FloquetData'); D = S.FloquetData;
        X = Orient(D.solution_state, 13); E = Orient(D.event_time, 9);
        P = Orient(D.model_parameters, 7); L = Orient(D.eigenvalues, 12);
        ok = find(all(isfinite(L), 1));
        for c = ok(round(linspace(0.2, 0.8, 3)*numel(ok)))
            Para = P(:, min(c, size(P,2)));
            tic; [~, lam, ~, info] = FiniteDifferenceMethod_Quadruped_v2([X(:,c); E(:,c)], Para); t = t + toc; count = count + 1;
            if ~info.accepted
                notes(end+1) = sprintf('%s col %d rejected: %s', files{f}(1:end-12), c, info.reasons{1}); %#ok<AGROW>
                worst = Inf; continue;
            end
            [~, order] = sort(abs(L(:,c)), 'descend');
            d = SpectrumDistance(lam, L(order(1:8), c));
            worst = max(worst, d); gaps(end+1) = info.rank_gap; %#ok<AGROW>
            notes(end+1) = sprintf('%s col %d %.1e (own level change %.0e)', files{f}(1:end-12), c, d, info.convergence); %#ok<AGROW>
        end
    end
    secs = t/max(count,1);
    row = {'V2.1 legacy parity', worst <= 1e-6, worst, 1e-6, char(strjoin(notes, ', '))};
end

%% V2.2 Same orbit, two apexes
function [row, gaps] = V22_ApexInvariance(root)
    folder = fullfile(root,'P2_All_Common_Quadrupedal_Gaits','0_Road_Map');
    cases = {'BD2_20_2_B2_G.mat', 200; 'BD2_20_2_H2_L_G.mat', 100};
    worst = 0; gaps = []; notes = strings(0);
    for i = 1:size(cases,1)
        S = load(fullfile(folder, cases{i,1}), 'results'); R = S.results(:, cases{i,2});
        apex = ApexStructure(R(1:22), R(23:29));
        other = find(~[apex.is_start] & [apex.regular], 1);
        R2 = PoincareSectionRegulation(R, struct('Rule','target','TargetPhaseBL',apex(other).phase_to_BL_TD));
        [~, l1, ~, i1] = FiniteDifferenceMethod_Quadruped_v2(R(1:22), R(23:29));
        [~, l2, ~, i2] = FiniteDifferenceMethod_Quadruped_v2(R2(1:22), R2(23:29));
        if ~(i1.accepted && i2.accepted)
            worst = Inf;
            notes(end+1) = sprintf('%s rejected: %s %s', cases{i,1}(10:end-4), ...
                strjoin(i1.reasons, ' '), strjoin(i2.reasons, ' ')); %#ok<AGROW>
            continue;
        end
        d = SpectrumDistance(l1, l2);
        worst = max(worst, d); gaps = [gaps, i1.rank_gap, i2.rank_gap]; %#ok<AGROW>
        notes(end+1) = sprintf('%s %.1e (stance legs %d vs %d)', cases{i,1}(10:end-4), d, ...
            i1.n_stance, i2.n_stance); %#ok<AGROW>
    end
    row = {'V2.2 apex invariance', worst <= 1e-5, worst, 1e-5, char(strjoin(notes, ', '))};
end

%% Helpers
function A = Orient(A, rows)
    A = squeeze(A);
    if size(A,1) ~= rows && size(A,2) == rows, A = A.'; end
end

function d = SpectrumDistance(a, b)
    % Largest distance after greedy nearest matching of two spectra.
    a = a(:); b = b(:); d = 0;
    for k = 1:numel(a)
        [m, j] = min(abs(b - a(k)));
        d = max(d, m); b(j) = Inf;
    end
end
