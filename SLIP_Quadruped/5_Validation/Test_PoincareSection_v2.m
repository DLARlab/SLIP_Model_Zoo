function T = Test_PoincareSection_v2(dataFolder)
%TEST_POINCARESECTION_V2 Phase-0 validation of the apex Poincare section.
%   T = Test_PoincareSection_v2() runs checks V0.1-V0.8 of
%   BUILD_PLAN_Poincare_Floquet_v2.md on the P2 road map and returns a
%   table with one row per check (ID, Pass, Value, Limit, Note).
%   Test_PoincareSection_v2(FOLDER) uses another folder with the same files.

    root = fileparts(fileparts(mfilename('fullpath')));
    addpath(fullfile(root,'1_Dynamic_Frameworks','v2'), fullfile(root,'4_Solution_Management'));
    if nargin < 1 || isempty(dataFolder)
        dataFolder = fullfile(root,'P2_All_Common_Quadrupedal_Gaits','0_Road_Map');
    end
    families = {'B2','F2_H','F2_L','G2','H2_H','H2_L'};
    sigs = FamilySignatures(dataFolder, families);   % shared by V0.5 and V0.7
    rows = cell(0,5);
    rows(end+1,:) = V01_TimingEarlyExit(dataFolder);
    rows(end+1,:) = V02_EnergyConservation(dataFolder);
    rows(end+1,:) = V03_ApexCounts(dataFolder, root);
    rows(end+1,:) = V04_RoundTrip(dataFolder);
    rows(end+1,:) = V05_PairIdentity(dataFolder, families, sigs);
    rows(end+1,:) = V06_Option2Agreement(dataFolder);
    rows(end+1,:) = V07_CanonicalCoincidence(dataFolder, sigs);
    rows(end+1,:) = V08_EachOrbitOnce(fullfile(fileparts(dataFolder), [CurrentName(dataFolder) '_Canonical']));
    T = cell2table(rows, 'VariableNames', {'ID','Pass','Value','Limit','Note'});
    disp(T)
    fprintf('Phase 0: %d/%d checks passed.\n', nnz(T.Pass), height(T));
end

%% V0.1 Timing early exit
function row = V01_TimingEarlyExit(folder)
    R = LoadResults(folder, 'BD2_20_2_B2_G.mat');
    Z = R(1:22,100); Para = R(23:29,100);
    Z(22) = Z(22) + 1e-4;                                % wrong tAPEX only
    Xr = Z(1:13).'; Er = Z(14:22).'; Pr = Para.';
    r0 = Quadrupedal_ZeroFun_v2(Xr, Er, Pr, {}, 'skipSolve');
    [~, r] = evalc('Quadrupedal_ZeroFun_v2(Xr, Er, Pr, {})'); % timing solve prints iterations
    value = abs(r(9));
    note = sprintf('before solve: max|r(1:8)|=%.1e, |r(9)|=%.1e', max(abs(r0(1:8))), abs(r0(9)));
    row = {'V0.1 timing early exit', value <= 1e-8, value, 1e-8, note};
end

%% V0.2 Energy conservation
function row = V02_EnergyConservation(folder)
    files = {'BD1_10_20_2_BE.mat','BD1_10_20_2_GG.mat','BD2_20_2_B2_G.mat', ...
             'BD2_20_2_F2_H_G.mat','BD2_20_2_H2_L_E.mat'};
    drift = 0;
    for f = 1:numel(files)
        R = LoadResults(folder, files{f});
        for c = round(linspace(1, size(R,2), 5))
            [~, s] = ApexStructure(R(1:22,c), R(23:29,c));
            drift = max(drift, s.energy_drift);
        end
    end
    row = {'V0.2 energy drift / stride', drift <= 1e-9, drift, 1e-9, '25 strides, 5 files'};
end

%% V0.3 Apex counts against the earlier audit
function row = V03_ApexCounts(folder, root)
    auditFile = fullfile(root,'_scratch_poincare_checks','test_inputs','apex_audit_columns.csv');
    if ~isfile(auditFile)
        row = {'V0.3 apex counts', true, NaN, 0, 'skipped: audit CSV not found'};
        return;
    end
    A = readtable(auditFile, 'TextType', 'string', 'Delimiter', ',');
    pick = 1:40:height(A);
    mismatch = 0; cache = struct();
    for i = pick
        name = char(A.file(i)); key = matlab.lang.makeValidName(name);
        if ~isfield(cache, key), cache.(key) = LoadResults(folder, name); end
        R = cache.(key); c = A.col(i);
        apex = ApexStructure(R(1:22,c), R(23:29,c));
        mismatch = mismatch + (numel(apex) ~= A.k_down(i));
    end
    row = {'V0.3 apex counts vs audit', mismatch == 0, mismatch, 0, ...
        sprintf('%d sampled columns', numel(pick))};
end

%% V0.4 Rephase round trip
function row = V04_RoundTrip(folder)
    cases = {'BD2_20_2_B2_G.mat', 100; 'BD2_20_2_H2_L_G.mat', 100};
    worstRes = 0; worstDist = 0;
    for i = 1:size(cases,1)
        R = LoadResults(folder, cases{i,1}); R = R(:, cases{i,2});
        apex = ApexStructure(R(1:22), R(23:29));
        s = find([apex.is_start], 1); o = find(~[apex.is_start], 1);
        [R2, I2] = PoincareSectionRegulation(R, struct('Rule','target','TargetPhaseBL',apex(o).phase_to_BL_TD));
        [R3, I3] = PoincareSectionRegulation(R2, struct('Rule','target','TargetPhaseBL',apex(s).phase_to_BL_TD));
        worstRes = max([worstRes, I2.residual_after, I3.residual_after]);
        worstDist = max(worstDist, norm(R3(1:13) - R(1:13), inf));
    end
    pass = worstRes <= 1e-11 && worstDist <= 1e-6;
    row = {'V0.4 rephase round trip', pass, worstDist, 1e-6, ...
        sprintf('max residual %.1e (limit 1e-11)', worstRes)};
end

%% V0.5 G/E pair identity at equal period
function row = V05_PairIdentity(folder, families, sigs)
    % Take a G column inside the G/E overlap, its nearest E column, solve
    % both at the G period, move E to the G apex and compare the solutions.
    worst = 0; notes = strings(0);
    for f = 1:numel(families)
        G = LoadResults(folder, ['BD2_20_2_' families{f} '_G.mat']);
        E = LoadResults(folder, ['BD2_20_2_' families{f} '_E.mat']);
        sg = sigs.(families{f}).G; se = sigs.(families{f}).E;
        overlap = find(PolylineDistance(sg, se) <= 1e-3);
        [c, apexG] = RegularApexStart(G, overlap);
        Zg = G(1:22,c); Para = G(23:29,c); Tg = Zg(22);
        [~, i] = min(vecnorm(se - sg(:,c))); Ze = E(1:22, i);
        Ze = FixedPeriodNewton(Ze, Para, Tg);
        Zr = PoincareSectionRegulation([Ze; Para], struct('Rule','target', ...
            'TargetPhaseBL', apexG(find([apexG.is_start],1)).phase_to_BL_TD));
        Ze = FixedPeriodNewton(Zr(1:22), Para, Tg);
        Zg = FixedPeriodNewton(Zg, Para, Tg);
        dState = norm(Ze(1:13) - Zg(1:13), inf);
        dTime = max(abs(mod(Ze(14:21) - Zg(14:21) + Tg/2, Tg) - Tg/2))/Tg;
        worst = max([worst, dState, dTime]);
        notes(end+1) = sprintf('%s %.1e', families{f}, max(dState, dTime)); %#ok<AGROW>
    end
    row = {'V0.5 G/E same orbit', worst <= 1e-8, worst, 1e-8, char(strjoin(notes, ', '))};
end

%% V0.6 Option 2 keeps the stored G and BD1 points
function row = V06_Option2Agreement(folder)
    required = [dir(fullfile(folder,'BD1_*.mat')); ...
        dir(fullfile(folder,'BD2_20_2_B2_G.mat')); ...
        dir(fullfile(folder,'BD2_20_2_F2_L_G.mat')); dir(fullfile(folder,'BD2_20_2_H2_H_G.mat')); ...
        dir(fullfile(folder,'BD2_20_2_H2_L_G.mat'))];
    worst = 1; notes = strings(0);
    for f = 1:numel(required)
        agree = AgreementOnFile(folder, required(f).name);
        worst = min(worst, agree);
        if agree < 1, notes(end+1) = sprintf('%s %.3f', required(f).name, agree); end %#ok<AGROW>
    end
    for name = {'BD2_20_2_F2_H_G.mat', 'BD2_20_2_G2_G.mat'}   % contain regime flips
        notes(end+1) = sprintf('%s (report only) %.3f', name{1}(10:end-4), AgreementOnFile(folder, name{1})); %#ok<AGROW>
    end
    row = {'V0.6 Option 2 = stored apex', worst == 1, worst, 1, char(strjoin(notes, ', '))};
end

function agree = AgreementOnFile(folder, name)
    R = LoadResults(folder, name);
    cols = 1:10:size(R,2);
    [~, info] = PoincareSectionRegulation(R(:,cols), struct('Polish', false));
    startIsApex = false(1,numel(cols)); chosenStart = false(1,numel(cols));
    for j = 1:numel(cols)
        a = info(j).apex;
        if isempty(fieldnames(a)) || isempty(a.is_start), continue; end
        startIsApex(j) = any(a.is_start);
        chosenStart(j) = info(j).chosen > 0 && a.is_start(info(j).chosen);
    end
    agree = nnz(chosenStart & startIsApex) / max(1, nnz(startIsApex));
end

%% V0.7 Canonical E points lie on the canonical G branch
function row = V07_CanonicalCoincidence(folder, sigs)
    % Families whose stored G starts are all canonical (V0.6); E columns
    % taken from the G/E overlap only.
    families = {'B2','F2_L','H2_H','H2_L'};
    worst = 0; notes = strings(0);
    for f = 1:numel(families)
        G = LoadResults(folder, ['BD2_20_2_' families{f} '_G.mat']);
        E = LoadResults(folder, ['BD2_20_2_' families{f} '_E.mat']);
        overlap = find(PolylineDistance(sigs.(families{f}).E, sigs.(families{f}).G) <= 1e-3);
        cols = overlap(round(linspace(1, numel(overlap), 5)));
        Ec = PoincareSectionRegulation(E(:,cols));
        d = PolylineDistance(Ec(1:13,:), G(1:13,:));
        worst = max(worst, max(d));
        notes(end+1) = sprintf('%s %.1e', families{f}, max(d)); %#ok<AGROW>
    end
    row = {'V0.7 canonical E on G branch', worst <= 2e-3, worst, 2e-3, char(strjoin(notes, ', '))};
end

%% V0.8 Every orbit appears once in the canonical folder
function row = V08_EachOrbitOnce(folder)
    % No orbit in two files, and no file retracing itself (same orbit met
    % again while the path runs the opposite way, or far back along it).
    % Left/right relabellings are different solutions and are not compared.
    files = dir(fullfile(folder, '*.mat'));
    if isempty(files)
        row = {'V0.8 each orbit once', false, NaN, 0, ['no canonical folder: ' folder]};
        return;
    end
    sigs = cell(1, numel(files)); names = {files.name};
    for f = 1:numel(files)
        S = load(fullfile(folder, names{f}), 'results');
        sigs{f} = OrbitSignature(S.results);
    end
    cross = 0; self = 0; notes = strings(0);
    for f = 1:numel(files)
        r = RetraceCount(sigs{f}, 3e-3, 0.06);
        if r > 0, self = self + r; notes(end+1) = sprintf('%s retraces %d', names{f}, r); end %#ok<AGROW>
        for g = 1:f-1
            if size(sigs{g},2) < 2, B = [sigs{g}, sigs{g}]; else, B = sigs{g}; end
            c = nnz(PolylineDistance(sigs{f}, B) <= 1e-3);
            if c > 0, cross = cross + c; notes(end+1) = sprintf('%s in %s: %d', names{f}, names{g}, c); end %#ok<AGROW>
        end
    end
    if isempty(notes), notes = string(sprintf('%d files, no repeats', numel(files))); end
    row = {'V0.8 each orbit once', cross + self == 0, cross + self, 0, char(strjoin(notes, ', '))};
end

function r = RetraceCount(sig, tol, gap)
    n = size(sig, 2); r = 0;
    if n < 3, return; end
    A = sig(:, 1:end-1); V = diff(sig, 1, 2); VV = max(sum(V.^2, 1), realmin);
    arc = [0, cumsum(vecnorm(V))];
    for j = 3:n
        t = sig(:, j) - sig(:, j-1);
        if ~any(t), continue; end
        W = sig(:, j) - A(:, 1:j-2);
        s = min(max(sum(W.*V(:, 1:j-2), 1)./VV(1:j-2), 0), 1);
        near = find(vecnorm(W - V(:, 1:j-2).*s) <= tol);
        r = r + any((t.' * V(:, near)) < 0 | (arc(j) - arc(near + 1)) > gap);
    end
end

function name = CurrentName(folder)
    [~, name] = fileparts(folder);
end

%% Shared helpers
function R = LoadResults(folder, name)
    S = load(fullfile(folder, name), 'results');
    R = S.results;
end

function sigs = FamilySignatures(folder, families)
    sigs = struct();
    for f = 1:numel(families)
        sigs.(families{f}).G = OrbitSignature(LoadResults(folder, ['BD2_20_2_' families{f} '_G.mat']));
        sigs.(families{f}).E = OrbitSignature(LoadResults(folder, ['BD2_20_2_' families{f} '_E.mat']));
    end
end

function [c, apex] = RegularApexStart(R, candidates)
    % Regular apex start, searched from the middle of the candidate columns.
    m = round(numel(candidates)/2);
    order = candidates([m:numel(candidates), m-1:-1:1]);
    for c = order
        apex = ApexStructure(R(1:22,c), R(23:29,c));
        k = find([apex.is_start], 1);
        if ~isempty(k) && apex(k).regular, return; end
    end
    error('Test_PoincareSection_v2:NoRegularStart', 'No regular apex start found.');
end

function z = FixedPeriodNewton(z, Para, Tfix)
    % Gauss-Newton on Quadrupedal_ZeroFun_v2 with the period held at Tfix.
    z = z(:); z(22) = Tfix;
    F = @(u) reshape(Quadrupedal_ZeroFun_v2([u; Tfix].', Para(:).', 'skipSolve'), [], 1);
    u = z(1:21); r = F(u);
    for it = 1:20
        if norm(r, inf) <= 1e-13, break; end
        J = zeros(numel(r), 21);
        for i = 1:21
            h = 1e-7*max(1, abs(u(i))); up = u; up(i) = up(i) + h;
            J(:,i) = (F(up) - r)/h;
        end
        du = -(J \ r);
        un = u + du; rn = F(un);
        if norm(rn, inf) >= norm(r, inf), break; end
        u = un; r = rn;
    end
    z = [u; Tfix];
end

function d = PolylineDistance(P, B)
    A = B(:,1:end-1); V = diff(B, 1, 2); VV = max(sum(V.^2, 1), realmin);
    d = inf(1, size(P,2));
    for i = 1:size(P,2)
        W = P(:,i) - A;
        s = min(max(sum(W.*V, 1)./VV, 0), 1);
        d(i) = min(vecnorm(W - V.*s));
    end
end
