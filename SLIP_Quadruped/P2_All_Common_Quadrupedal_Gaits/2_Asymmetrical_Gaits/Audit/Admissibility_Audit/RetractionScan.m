function T = RetractionScan()
%RETRACTIONSCAN Swing-leg angle rate just before each touchdown (audit script).
%   tdRate(L) = dalpha of leg L at the last swing sample before its
%   touchdown (relative to the torso); tdAbs(L) = dalpha + dphi there.
%   Retraction: tdRate < 0 (the foot swings backwards when it lands).
    here = fileparts(mfilename('fullpath'));              % .../2_Asymmetrical_Gaits/Audit/Admissibility_Audit
    p2 = fileparts(fileparts(fileparts(here)));           % P2_All_Common_Quadrupedal_Gaits
    ga = fullfile(p2, '2_Asymmetrical_Gaits');
    files = [ListMat(fullfile(ga, 'C0')), ListMat(fullfile(ga, 'C1')), ListMat(fullfile(ga, 'C2')), ...
        fullfile(p2, {'PIP_10_20_2_Spread.mat', 'PK_B2_Parent.mat', 'B2_10_20_2_G.mat', 'BIP_10_20_2.mat', 'BS_10_20_2_BIP_Child.mat'})];
    rows = cell(0, 13); t0 = tic;
    for f = 1:numel(files)
        S = load(files{f}, 'results'); R = S.results; [~, name] = fileparts(files{f});
        for j = 1:size(R, 2)
            [r, a] = TDRates(R(:, j));
            rows(end+1, :) = [{name, j, R(1,j)}, num2cell(r), num2cell(a), {max(r)}, {max(a)}]; %#ok<AGROW>
        end
        fprintf('%-28s %5d cols %4.0f s\n', name, size(R,2), toc(t0));
    end
    T = cell2table(rows, 'VariableNames', {'file','col','dx','rBL','rFL','rBR','rFR', ...
        'aBL','aFL','aBR','aFR','maxRate','maxAbs'});
    writetable(T, fullfile(here, 'retraction_scan.csv'));
end

function L = ListMat(folder)
    d = dir(fullfile(folder, '*.mat')); L = fullfile(folder, {d.name});
end

function [r, a] = TDRates(c)
    r = nan(1, 4); a = nan(1, 4);
    try
        [~, t, Y, P] = Quadrupedal_ZeroFun_v2(c(1:22).', c(23:29).', 'skipSolve');
    catch
        return;
    end
    rateCol = [8 10 12 14];
    for L = 1:4
        td = P(2*L - 1);
        k = find(abs(t - td) < 1e-12, 1, 'first');   % first row at the event: state before the reset
        if isempty(k) || td < 1e-12, continue; end
        r(L) = Y(k, rateCol(L));
        a(L) = Y(k, rateCol(L)) + Y(k, 6);
    end
end
