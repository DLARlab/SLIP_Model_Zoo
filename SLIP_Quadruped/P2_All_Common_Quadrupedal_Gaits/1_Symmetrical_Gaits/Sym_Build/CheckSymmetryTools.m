function report = CheckSymmetryTools(outFile)
%CHECKSYMMETRYTOOLS Check leg renaming and symmetry polish on legacy orbits.
%   REPORT = CheckSymmetryTools(OUTFILE) runs the checks from the repository
%   root with Sym_Build on the path and writes a text report to OUTFILE.
%   REPORT contains a pass flag for each check and the aggregate passAll.

    modelRoot = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    addpath(genpath(fullfile(modelRoot, '1_Dynamic_Frameworks')), ...
        genpath(fullfile(modelRoot, '2_Graphic_ToolBox')), ...
        genpath(fullfile(modelRoot, '3_Numerical_Search')), ...
        genpath(fullfile(modelRoot, '4_Solution_Management')));
    legacyRoot = fullfile(modelRoot, 'P2_All_Common_Quadrupedal_Gaits', ...
        '1_Symmetrical_Gaits', 'Legacy_S1');

    [report, renameLines] = CheckRenaming(legacyRoot);
    [report.passDriftedColumns, driftLines] = CheckDriftedColumns(legacyRoot);
    [report.passRandomColumns, sampleLines] = CheckRandomColumns(legacyRoot);
    report.passAll = all(cell2mat(struct2cell(report)));

    lines = [{'CheckSymmetryTools'; 'Leg renaming'}; renameLines; ...
        {'Symmetry polish'}; driftLines; sampleLines; ...
        {sprintf('All checks pass: %d', report.passAll)}];
    [fid, message] = fopen(outFile, 'wt');
    assert(fid ~= -1, 'Cannot open %s for writing: %s', char(outFile), message);
    closeFile = onCleanup(@() fclose(fid));
    reportText = strjoin(lines, newline);
    fprintf(fid, '%s\n', reportText);
    fprintf('%s\n', reportText);
end

function [report, lines] = CheckRenaming(legacyRoot)
    pace = LoadBranch(fullfile(legacyRoot, 'Pace_10_20_2.mat'));
    trot = LoadBranch(fullfile(legacyRoot, 'Trot_10_20_2.mat'));
    tolt = LoadBranch(fullfile(legacyRoot, 'Tolt_10_20_2.mat'));
    [paceHind, hindInfo] = RenameLegs(pace, 'hind');
    [paceFore, foreInfo] = RenameLegs(pace, 'fore');
    [toltBoth, bothInfo] = RenameLegs(tolt, 'both');
    [toltFore, toltForeInfo] = RenameLegs(tolt, 'fore');

    fore = paceFore(1:22, :);
    assert(size(fore, 2) >= 2, 'Expected at least two pace columns to estimate tangents.');
    % Centered secants in the interior and one-sided secants at the ends.
    tangents = [fore(:, 2) - fore(:, 1), fore(:, 3:end) - fore(:, 1:end-2), ...
        fore(:, end) - fore(:, end-1)];
    tangentNorms = vecnorm(tangents, 2, 1);
    tangents = tangents ./ tangentNorms;
    difference = paceHind(1:22, :) - fore;
    paceSlide = sum(tangents .* difference, 1);
    paceError = vecnorm(difference - tangents .* paceSlide, inf, 1);
    report.passPaceAgreement = all(isfinite(tangentNorms) & tangentNorms > 0 & paceError <= 1e-8);

    renamedResiduals = [hindInfo.residualAfter, foreInfo.residualAfter, ...
        bothInfo.residualAfter, toltForeInfo.residualAfter];
    report.passRenamedResiduals = all(renamedResiduals <= 1e-9);

    paceMask = ismember(OrbitLabels(pace), ["PC", "PC-W"]);
    hindLabels = OrbitLabels(paceHind(:, paceMask));
    foreLabels = OrbitLabels(paceFore(:, paceMask));
    badHind = nnz(~ismember(hindLabels, ["TR", "TR-W"]));
    badFore = nnz(~ismember(foreLabels, ["TR", "TR-W"]));
    report.passPaceLabels = any(paceMask) && badHind == 0 && badFore == 0;

    % Put the stored references in the same apex and event-time chart.
    [trot, trotRegInfo] = CanonicalReference(trot);
    [toltReference, toltRegInfo] = CanonicalReference(tolt);
    apexStatuses = [{hindInfo.poincareStatus}, {foreInfo.poincareStatus}, ...
        {bothInfo.poincareStatus}, {toltForeInfo.poincareStatus}, ...
        {trotRegInfo.status}, {toltRegInfo.status}];
    failedApexes = nnz(~ismember(apexStatuses, {'canonical', 'shifted'}));
    report.passCanonicalApex = failedApexes == 0;

    dHind = PolylineDistances(paceHind(1:22, :), trot(1:22, :));
    dFore = PolylineDistances(paceFore(1:22, :), trot(1:22, :));
    hindStats = [median(dHind), prctile(dHind, 95), max(dHind)];
    foreStats = [median(dFore), prctile(dFore, 95), max(dFore)];
    report.passPacePolyline = all(isfinite([dHind, dFore])) && ...
        all(hindStats(1:2) <= [1e-4, 1e-3]) && ...
        all(foreStats(1:2) <= [1e-4, 1e-3]);

    toltMove = ColumnChanges(toltBoth, toltReference);
    report.passToltAgreement = all(toltMove <= 1e-8);

    % The footfall sequence depends only on the event times.
    sequences = ["lateral", "diagonal", ""];
    swapped = ["diagonal", "lateral", ""];
    badSequence = 0;
    for j = 1:size(tolt, 2)
        [~, ~, ~, ~, before] = Gait_Identification(tolt(1:22, j));
        [~, ~, ~, ~, after] = Gait_Identification(toltFore(1:22, j));
        expected = swapped(sequences == string(before.footfallSequence));
        if ~isscalar(expected) || string(after.footfallSequence) ~= expected
            badSequence = badSequence + 1;
        end
    end
    report.passToltSequence = badSequence == 0;

    lines = {
        sprintf(['  Pace hind vs fore: max transverse error %.6g (<= 1e-8), ' ...
            'max tangential slide %.6g, pass %d'], ...
            max(paceError), max(abs(paceSlide)), report.passPaceAgreement);
        sprintf('  Renamed residuals: max %.6g (<= 1e-9), pass %d', ...
            max(renamedResiduals), report.passRenamedResiduals);
        sprintf('  Canonical apex: %d failed columns across renames and references, pass %d', ...
            failedApexes, report.passCanonicalApex);
        sprintf('  Pace labels: %d PC/PC-W columns, %d hind and %d fore mismatches, pass %d', ...
            nnz(paceMask), badHind, badFore, report.passPaceLabels);
        sprintf('  Pace hind to canonical trot polyline: median %.6g, p95 %.6g, max %.6g', ...
            hindStats(1), hindStats(2), hindStats(3));
        sprintf('  Pace fore to canonical trot polyline: median %.6g, p95 %.6g, max %.6g', ...
            foreStats(1), foreStats(2), foreStats(3));
        sprintf('  Polyline thresholds: median <= 1e-4, p95 <= 1e-3, pass %d', ...
            report.passPacePolyline);
        sprintf('  Tolt both vs canonical original: max change %.6g (<= 1e-8), pass %d', ...
            max(toltMove), report.passToltAgreement);
        sprintf('  Tolt fore sequence: %d mismatches in %d columns, pass %d', ...
            badSequence, size(tolt, 2), report.passToltSequence)};
end

function [pass, lines] = CheckDriftedColumns(legacyRoot)
    files = {
        fullfile('Pace', 'kl', 'BD1_11_20_2_PC.mat');
        fullfile('Pace', 'ks', 'BD1_10_30_2_PC.mat');
        fullfile('Trot', 'BD1_10_25_2_TR.mat');
        fullfile('Trot', 'BD1_10_27_2_TR.mat');
        fullfile('Trot', 'BD1_10_30_2_TR.mat')};
    % Each branch has the bare PC or TR label on its other columns.
    expected = ["PC", "PC", "TR", "TR", "TR"];
    lines = cell(numel(files), 1);
    pass = true;
    for k = 1:numel(files)
        branch = LoadBranch(fullfile(legacyRoot, files{k}));
        % Find timing candidates first, then confirm the full label.
        candidates = find(OrbitLabels(branch(1:22, :)) == "TL-A");
        columns = candidates(OrbitLabels(branch(:, candidates)) == "TL-A");
        if numel(columns) ~= 1
            lines{k} = sprintf('  %s: expected one TL-A column, found %d, pass 0', ...
                files{k}, numel(columns));
            pass = false;
            continue;
        end
        [polished, polishInfo] = SymmetricPolish(branch(:, columns), expected(k));
        [~, label, ~, ~, gaitInfo] = Gait_Identification(polished);
        pairDefect = gaitInfo.pairDefect;
        residual = polishInfo.residualAfter;
        ok = label == expected(k) && pairDefect <= 1e-10 && residual <= 1e-10;
        pass = pass && ok;
        lines{k} = sprintf('  %s column %d: TL-A -> %s, pair defect %.6g, residual %.6g, pass %d', ...
            files{k}, columns, char(label), pairDefect, residual, ok);
    end
end

function [pass, lines] = CheckRandomColumns(legacyRoot)
    files = dir(fullfile(legacyRoot, '**', '*.mat'));
    paths = sort(fullfile(string({files.folder}), string({files.name})));
    branches = cell(1, numel(paths));
    for k = 1:numel(paths)
        branches{k} = LoadBranch(paths(k));
    end
    pool = [branches{:}];
    assert(size(pool, 2) >= 100, 'Expected at least 100 legacy solution columns.');

    previousRng = rng;
    restoreRng = onCleanup(@() rng(previousRng));
    rng(2);
    sample = pool(:, randperm(size(pool, 2), 100));
    labels = OrbitLabels(sample);
    classes = strings(size(labels));
    classes(startsWith(labels, "PC")) = "PC";
    classes(startsWith(labels, "TR")) = "TR";
    classes(startsWith(labels, "TL")) = "symmetric";

    statuses = strings(size(labels));
    moves = NaN(size(labels));
    droppedRanks = NaN(size(labels));
    for j = find(classes ~= "")
        [polished, info] = SymmetricPolish(sample(:, j), classes(j));
        statuses(j) = string(info.status);
        moves(j) = ColumnChanges(polished, sample(:, j));
        droppedRanks(j) = info.droppedRank;
    end
    rejected = nnz(statuses == "rejected");
    pass = all(moves <= 1e-8) && rejected == 0;
    lines = {
        sprintf(['  Random sample: %d columns from %d branches, max change %.6g (<= 1e-8), ' ...
            '%d polished, %d unchanged, %d rejected, %d without a class, pass %d'], ...
            numel(labels), numel(paths), max(moves), nnz(statuses == "polished"), ...
            nnz(statuses == "unchanged"), rejected, nnz(classes == ""), pass);
        sprintf('  Random sample droppedRank counts: 0 in %d columns, 1 in %d, 2 or more in %d', ...
            nnz(droppedRanks == 0), nnz(droppedRanks == 1), nnz(droppedRanks >= 2))};
end

function branch = LoadBranch(path)
    data = load(path, 'results');
    assert(isfield(data, 'results') && isnumeric(data.results) && ...
        ismatrix(data.results) && size(data.results, 1) == 29 && ...
        ~isempty(data.results), 'Expected nonempty 29-row results in %s.', char(path));
    branch = data.results;
end

function [results, info] = CanonicalReference(results)
    [results, info] = PoincareSectionRegulation(results);
    for j = 1:size(results, 2)
        results(1:22, j) = EventTimingRegulation(results(1:22, j));
    end
end

function labels = OrbitLabels(results)
    labels = strings(1, size(results, 2));
    for j = 1:numel(labels)
        [~, labels(j)] = Gait_Identification(results(:, j));
    end
end

function moves = ColumnChanges(a, b)
    moves = vecnorm(a(1:22, :) - b(1:22, :), inf, 1);
end

function distances = PolylineDistances(points, vertices)
    starts = vertices(:, 1:end-1);
    edges = diff(vertices, 1, 2);
    squaredLengths = sum(edges.^2, 1);
    % A repeated vertex contributes its point distance.
    squaredLengths(squaredLengths == 0) = 1;
    distances = NaN(1, size(points, 2));
    for j = 1:numel(distances)
        offsets = points(:, j) - starts;
        fractions = max(0, min(1, sum(offsets .* edges, 1) ./ squaredLengths));
        distances(j) = min(vecnorm(offsets - edges .* fractions, 2, 1));
    end
end
