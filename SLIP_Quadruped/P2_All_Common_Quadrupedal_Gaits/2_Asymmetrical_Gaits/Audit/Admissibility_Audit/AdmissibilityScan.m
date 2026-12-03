function T = AdmissibilityScan(step)
%ADMISSIBILITYSCAN Contact admissibility of the stored P2 branches (audit script).
%   Per sampled column: mean speed, min stance leg force (negative = the
%   leg pulls on the ground), min swing-foot clearance (negative = a
%   swinging foot below the ground), min body height, min stance leg
%   length, residual of Quadrupedal_ZeroFun_v2 ('skipSolve').
    if nargin < 1, step = 10; end
    here = fileparts(mfilename('fullpath'));              % .../2_Asymmetrical_Gaits/Audit/Admissibility_Audit
    p2 = fileparts(fileparts(fileparts(here)));           % P2_All_Common_Quadrupedal_Gaits
    files = [fullfile(p2, {'PIP_10_20_2.mat', 'PIP_10_20_2_Spread.mat', 'PIP_Delayed_Analytic_10_20_2.mat', ...
        'PK_B2_Parent.mat', 'B2_10_20_2_G.mat', 'BIP_10_20_2.mat', 'BS_10_20_2_BIP_Child.mat'}), ...
        ListMat(fullfile(p2, '2_Asymmetrical_Gaits', 'C0')), ListMat(fullfile(p2, '2_Asymmetrical_Gaits', 'C1')), ...
        ListMat(fullfile(p2, '2_Asymmetrical_Gaits', 'C2'))];
    rows = cell(0, 11); t0 = tic;
    for f = 1:numel(files)
        S = load(files{f}, 'results'); R = S.results; N = size(R, 2);
        [~, name] = fileparts(files{f});
        cols = unique([1:step:N, N]);
        for j = cols
            m = Metrics(R(:, j));
            rows(end+1, :) = {name, j, R(1,j), R(2,j), R(22,j), m.meanSpeed, m.minLegForce, ...
                m.minClearance, m.minBody, m.minLegLength, m.residual}; %#ok<AGROW>
        end
        fprintf('%-34s %4d cols  %.0f s\n', name, numel(cols), toc(t0));
    end
    T = cell2table(rows, 'VariableNames', {'file', 'col', 'dx', 'y', 'T', 'meanSpeed', ...
        'minLegForce', 'minClearance', 'minBody', 'minLegLength', 'residual'});
    writetable(T, fullfile(here, 'admissibility_scan.csv'));
    G = groupsummary(T, 'file', {'min', 'max'}, {'minLegForce', 'minClearance', 'residual'});
    disp(G);
end

function L = ListMat(folder)
    d = dir(fullfile(folder, '*.mat')); L = fullfile(folder, {d.name});
end

function m = Metrics(c)
    m = struct('meanSpeed', NaN, 'minLegForce', NaN, 'minClearance', NaN, 'minBody', NaN, ...
        'minLegLength', NaN, 'residual', NaN);
    try
        [res, t, Y, P, G] = Quadrupedal_ZeroFun_v2(c(1:22).', c(23:29).', 'skipSolve');
    catch
        return;
    end
    l = c(26); lb = c(28);
    m.residual = norm(res);
    m.meanSpeed = (Y(end,1) - Y(1,1)) / (t(end) - t(1));
    m.minBody = min(Y(:,3));
    yB = Y(:,3) - lb*sin(Y(:,5)); yF = Y(:,3) + (1-lb)*sin(Y(:,5));
    hip = {yB, yF, yB, yF}; angle = [7 9 11 13];
    force = inf; clear = inf; len = inf;
    for L = 1:4
        on = InContact(t(:), P(2*L-1), P(2*L));
        a = Y(:, angle(L)) + Y(:,5);
        if any(on)
            force = min(force, min(G(on, L)));
            len = min(len, min(hip{L}(on) ./ cos(a(on))));
        end
        off = ~on;
        if any(off)
            clear = min(clear, min(hip{L}(off) - l*cos(a(off))));
        end
    end
    m.minLegForce = force; m.minClearance = clear; m.minLegLength = len;
end

function c = InContact(t, td, lo)
    if td < lo
        c = t > td & t < lo;
    else
        c = t < lo | t > td;
    end
end
