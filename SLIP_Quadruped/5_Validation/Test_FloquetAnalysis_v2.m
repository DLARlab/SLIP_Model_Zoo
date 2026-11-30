function T = Test_FloquetAnalysis_v2()
%TEST_FLOQUETANALYSIS_V2 Phase-3 validation of FloquetAnalysis_Quadruped_v2.
%   T = Test_FloquetAnalysis_v2() runs V3.1 of BUILD_PLAN_Poincare_Floquet_v2.md:
%     V3.1a  detector on the legacy spectra stored for the five reference
%            parents (BD1 FG, HE, BG, BE and PK) recovers every legacy
%            Stage-1 detection with the same type, within one bracket
%     V3.1b  full pipeline (live FDM) on windows around FG->GG and HE->GE

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), fullfile(root,'4_Solution_Management'), ...
        fullfile(root,'3_Numerical_Continuation','2_Floquet_Algorithm'));
    legacy = fullfile(root,'3_Numerical_Continuation','2_Floquet_Analysis_v2');
    targets = { ...
        'BD1_20_2_FG', {'+1', 5.91164849250641}; ...
        'BD1_20_2_HE', {'+1', 6.13616758001764}; ...
        'BD1_20_2_BG', {'+1', 4.50647796653763; '+1', 5.64573868255455}; ...
        'BD1_20_2_BE', {'+1', 4.83385401122007; '+1', 6.04811288359642}; ...
        'PK_20_2',     {'complex', 4.43409717913492; '+1', 4.43412169706273}};
    rows = cell(0,5);
    rows(end+1,:) = V31a_StoredSpectra(legacy, targets);
    rows(end+1,:) = V31b_LivePipeline(legacy, targets([1 2],:));
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    disp(T)
    fprintf('Phase 3: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

%% V3.1a Detector on stored legacy spectra
function row = V31a_StoredSpectra(legacy, targets)
    missing = 0; notes = strings(0);
    for t = 1:size(targets,1)
        S = load(fullfile(legacy,'reference_data','viewer_datasets',[targets{t,1} '_floquet.mat']), 'FloquetData');
        D = S.FloquetData;
        X = Orient(D.solution_state, 13); E = Orient(D.event_time, 9); L = Orient(D.eigenvalues, 12);
        P = Orient(D.model_parameters, 7); n = size(X,2);
        if size(P,2) == 1, P = repmat(P, 1, n); end
        V = D.eigenvectors; if size(V,3) ~= n, V = permute(V, [2 3 1]); end
        results = [X; E; P];
        spectra = struct('lambda', L, 'V', V, 'accepted', all(isfinite(L), 1));
        opts = struct('Spectra', spectra, 'Verbose', false, 'LogFile', tempname, ...
            'Coordinate', D.continuation_parameter(:).');
        F = FloquetAnalysis_Quadruped_v2(results, 1:n, [], opts);
        [miss, note] = MatchTargets(F, targets{t,2});
        missing = missing + miss;
        notes(end+1) = sprintf('%s: %s', targets{t,1}, note); %#ok<AGROW>
    end
    row = {'V3.1a detector on legacy spectra', missing == 0, missing, 0, char(strjoin(notes, ' ; '))};
end

%% V3.1b Live pipeline on windows around two +1 crossings
function row = V31b_LivePipeline(legacy, targets)
    dirs = {'FG_GG_bifurcation', 'GE_HE_bifurcation'};
    missing = 0; notes = strings(0);
    for t = 1:size(targets,1)
        S = load(fullfile(legacy,'reference_experiments',dirs{t},'data','parent_branch',[targets{t,1} '.mat']), 'results');
        R = S.results; dx = R(1,:); target = targets{t,2}{1,2};
        % dx can pass the target more than once (folds): try every bracket
        brackets = find((dx(1:end-1) - target).*(dx(2:end) - target) <= 0);
        for a = brackets
            cols = max(1, a-6):min(size(R,2), a+7);
            F = FloquetAnalysis_Quadruped_v2(R, cols, [], struct('Verbose', false, 'LogFile', tempname));
            [miss, note] = MatchTargets(F, targets{t,2});
            if miss == 0, break; end
        end
        missing = missing + miss;
        notes(end+1) = sprintf('%s cols %d-%d (accepted %d/%d, %.1f s/pt): %s', targets{t,1}, cols(1), cols(end), ...
            nnz(F.accepted), numel(cols), mean(F.seconds, 'omitnan'), note); %#ok<AGROW>
    end
    row = {'V3.1b live pipeline', missing == 0, missing, 0, char(strjoin(notes, ' ; '))};
end

%% Helpers
function [missing, note] = MatchTargets(F, list)
    missing = 0; parts = strings(0);
    b = F.bifurcations;
    for i = 1:size(list,1)
        type = list{i,1}; s = list{i,2};
        hit = false; best = Inf;
        for j = 1:numel(b)
            if ~strcmp(b(j).type, type), continue; end
            c = b(j).columns; k = find(F.indices == c(1)) : find(F.indices == c(2));
            width = max(abs(diff(F.coordinate(k))), 1e-9);
            d = abs(b(j).coordinate - s); best = min(best, d);
            hit = hit || d <= max(2*width, 1e-4);
        end
        missing = missing + ~hit;
        parts(end+1) = sprintf('%s@%.4f %s (|d| %.1e)', type, s, ternary(hit,'found','MISSING'), best); %#ok<AGROW>
    end
    note = sprintf('%s; %d detections in total', strjoin(parts, ', '), numel(b));
end

function A = Orient(A, rows)
    A = squeeze(A);
    if size(A,1) ~= rows && size(A,2) == rows, A = A.'; end
end

function out = ternary(c, a, b)
    if c, out = a; else, out = b; end
end
