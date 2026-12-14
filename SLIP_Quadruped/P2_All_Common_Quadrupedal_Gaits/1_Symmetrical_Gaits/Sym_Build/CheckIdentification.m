function report = CheckIdentification(beforeFile, outFile)
%CHECKIDENTIFICATION Check gait labels, measurements and branch names.
%   REPORT = CheckIdentification(BEFOREFILE, OUTFILE) reads the saved label
%   baseline L, compares each branch column, and checks timing fixtures and
%   filename parsing. Run from the repository root with this function on
%   the path. The text report is printed and saved to OUTFILE.

    modelRoot = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    addpath(genpath(fullfile(modelRoot, '1_Dynamic_Frameworks')), ...
        genpath(fullfile(modelRoot, '2_Graphic_ToolBox')), ...
        genpath(fullfile(modelRoot, '3_Numerical_Search')), ...
        genpath(fullfile(modelRoot, '4_Solution_Management')));
    report = struct();
    [report.passFixtures, fixtureLines] = CheckFixtures();
    [report.passLabels, report.filesCompared, report.columnsCompared, ...
        report.mismatches, report.maxStanceChanges, labelLines] = CheckLabels(beforeFile, modelRoot);
    [report.passParser, parserLines] = CheckParser();
    report.passAll = report.passFixtures && report.passLabels && report.passParser;

    lines = [{'CheckIdentification'; sprintf('Baseline: %s', char(beforeFile))}; ...
        fixtureLines; labelLines; parserLines; {sprintf('All checks pass: %d', report.passAll)}];
    [fid, message] = fopen(outFile, 'wt');
    assert(fid ~= -1, 'Cannot open %s for writing: %s', char(outFile), message);
    closeFile = onCleanup(@() fclose(fid));
    reportText = strjoin(lines, newline);
    fprintf(fid, '%s\n', reportText);
    fprintf('%s\n', reportText);
end

function [pass, lines] = CheckFixtures()
    previousRng = rng;
    restoreRng = onCleanup(@() rng(previousRng));
    rng(1);
    origins = [0 0.299999982 1e-9 3e-9 rand(1, 21)];
    td25 = [0 .25 .5 .75];
    td15 = [0 .15 .5 .65];
    pace = [0 0 .5 .5];
    trot = [0 .5 .5 0];
    swapHind = [3 2 1 4];
    swapFore = [1 4 3 2];
    % Hind touchdown and liftoff share a group despite near-full raw duties.
    shortHindGaps = [(1 - 5e-9) .35 (.5 - 5e-9) .85];
    % Columns: fixture, touchdown, liftoff, label, maxStance, flights, sequence.
    fixtures = {
        'F1', [0 .299999991 .5 .799999991], [.299999998 .800000009 .799999998 .300000009], 'TL-A', 2, 0, 'lateral';
        'F2', td25, mod(td25 + (.5 + 1e-4), 1), 'TL-W', 3, 0, 'lateral';
        'F3', td25, mod(td25 + (.5 + 5e-9), 1), 'TL-A', 2, 0, 'lateral';
        'F4', td25, mod(td25 + .30, 1), 'TL-A', 2, 0, 'lateral';
        'F5', td15, mod(td15 + .20, 1), 'TL-A', 2, 2, 'lateral';
        'F6', td25, mod(td25 + .10, 1), 'TL', 1, 4, 'lateral';
        'F7', pace, [.4 .4 .9 .9], 'PC', 2, 2, '';
        'F8', trot, [.4 .9 .9 .4], 'TR', 2, 2, '';
        'F9', trot, [.6 .1 .1 .6], 'TR-W', 4, 0, '';
        'F7 hind swap', pace(swapHind), mod(pace(swapHind) + .4, 1), 'TR', 2, 2, '';
        'F5 fore swap', td15(swapFore), mod(td15(swapFore) + .20, 1), 'TL-A', 2, 2, 'diagonal';
        'Near-full duty', td25, shortHindGaps, 'TL-W', 3, 0, 'lateral';
        'Near-zero duty', td25, [5e-9 .55 (.5 + 5e-9) .05], 'TL', 1, 2, 'lateral'};
    names = {'valid and symmetric', 'abbr', 'key', 'maxStance', 'flights', ...
        'missing speed', 'duty', 'lateralPhase', 'footfallSequence', 'symmetryDefect', 'pairDefect'};

    X = zeros(22, 1);
    X(2) = 1;
    X(22) = 1;
    failures = 0;
    details = cell(0, 1);
    for k = 1:size(fixtures, 1)
        [name, td, lo, expectedAbbr, expectedStance, expectedFlights, expectedSequence] = deal(fixtures{k, :});
        expectedDuty = mod(lo - td, 1);
        expectedPhase = mod(td(2) - td(1), 1);
        for s = origins
            X([14 16 18 20]) = mod(td - s, 1);
            X([15 17 19 21]) = mod(lo - s, 1);
            [~, abbr, ~, ~, info] = Gait_Identification(X);
            pairOK = isfinite(info.pairDefect);
            if strcmp(name, 'F5') || strcmp(name, 'F5 fore swap')
                pairOK = info.pairDefect > 0.1;
            elseif startsWith(expectedAbbr, 'PC') || startsWith(expectedAbbr, 'TR')
                pairOK = info.pairDefect == 0;
            end
            checks = [info.valid && info.symmetric, strcmp(abbr, expectedAbbr), ...
                strcmp(info.key, expectedAbbr), info.maxStance == expectedStance, ...
                info.flights == expectedFlights, isnan(info.meanSpeed) && ~info.inPlace, ...
                isequal(size(info.duty), [1 4]) && all(abs(info.duty - expectedDuty) <= 1e-15), ...
                abs(info.lateralPhase - expectedPhase) <= 1e-15, ...
                strcmp(info.footfallSequence, expectedSequence), ...
                info.symmetryDefect <= 1e-15, pairOK];
            if ~all(checks)
                failures = failures + 1;
                if failures <= 20
                    details{end + 1, 1} = sprintf('  %s at shift %.17g: %s (abbr %s)', ...
                        name, s, strjoin(names(~checks), ', '), char(abbr)); %#ok<AGROW>
                end
            end
        end
    end
    X(22) = 0;
    [~, ~, ~, ~, invalid] = Gait_Identification(X);
    defaultsOK = ~invalid.valid && isequaln(invalid.duty, NaN(1, 4)) && ...
        isnan(invalid.lateralPhase) && isempty(invalid.footfallSequence) && ...
        isnan(invalid.symmetryDefect) && isnan(invalid.pairDefect);
    if ~defaultsOK
        failures = failures + 1;
        details{end + 1, 1} = '  Invalid period: unexpected measurement defaults';
    end
    pass = failures == 0;
    lines = [{sprintf('Timing fixtures: %d cases at %d origins plus invalid period, %d failures', ...
        size(fixtures, 1), numel(origins), failures)}; details];
end

function [pass, files, columns, mismatches, changes, lines] = CheckLabels(beforeFile, modelRoot)
    files = 0;
    columns = 0;
    mismatches = 0;
    changes = 0;
    mismatchLines = cell(0, 1);
    changeLines = cell(0, 1);
    try
        data = load(beforeFile, 'L');
        assert(isfield(data, 'L') && isstruct(data.L) && ~isempty(data.L), ...
            'Expected a nonempty baseline struct array L.');
        L = data.L;
        fields = {'abbr', 'key', 'flights', 'maxStance', 'symmetric'};
        assert(all(isfield(L, [{'file'} fields])), 'Baseline L is missing required fields.');
    catch ME
        pass = false;
        mismatches = 1;
        lines = {'Baseline comparison: 0 files, 0 columns, 1 mismatch, 0 maxStance changes'; ...
            sprintf('  %s', ME.message)};
        return;
    end

    for k = 1:numel(L)
        old = L(k);
        path = char(old.file);
        branchFile = fullfile(fileparts(modelRoot), path);
        if ~isfile(branchFile)
            branchFile = fullfile(modelRoot, path);
        end
        try
            branch = load(branchFile, 'results');
            assert(isfield(branch, 'results') && isnumeric(branch.results) && ...
                ismatrix(branch.results) && size(branch.results, 1) == 29, 'Expected 29-row results.');
            results = branch.results;
            N = size(results, 2);
            assert(N > 0 && all(cellfun(@(field) numel(old.(field)) == N, fields)), ...
                'Baseline and results column counts differ.');
        catch ME
            mismatches = mismatches + 1;
            if mismatches <= 20
                mismatchLines{end + 1, 1} = sprintf('  %s: %s', path, ME.message); %#ok<AGROW>
            end
            continue;
        end
        files = files + 1;
        columns = columns + N;
        oldAbbr = string(old.abbr);
        oldKey = string(old.key);
        asymmetricalFile = contains(path, '2_Asymmetrical_Gaits');
        for j = 1:N
            [~, abbr, ~, ~, info] = Gait_Identification(results(:, j));
            expectedAbbr = char(oldAbbr(j));
            if ~asymmetricalFile && info.symmetric && info.inPlace && numel(expectedAbbr) >= 2
                expectedAbbr = [expectedAbbr(1:2) 'IP' expectedAbbr(3:end)];
            end
            changedStance = ~isequaln(info.maxStance, old.maxStance(j));
            symmetricalColumn = info.symmetric && old.symmetric(j);
            if changedStance && symmetricalColumn
                changes = changes + 1;
                if changes <= 20
                    changeLines{end + 1, 1} = sprintf('  %s, column %d: %g -> %g (%s -> %s)', ...
                        path, j, old.maxStance(j), info.maxStance, char(oldAbbr(j)), char(abbr)); %#ok<AGROW>
                end
            end
            if ~strcmp(abbr, expectedAbbr) || ~strcmp(info.key, oldKey(j)) || ...
                    ~isequaln(info.flights, old.flights(j)) || info.symmetric ~= old.symmetric(j) || ...
                    (changedStance && ~symmetricalColumn)
                mismatches = mismatches + 1;
                if mismatches <= 20
                    mismatchLines{end + 1, 1} = sprintf(['  %s, column %d: abbr %s -> %s (expected %s), ' ...
                        'key %s -> %s, flights %g -> %g, maxStance %g -> %g, symmetric %d -> %d'], ...
                        path, j, char(oldAbbr(j)), char(abbr), expectedAbbr, char(oldKey(j)), info.key, ...
                        old.flights(j), info.flights, old.maxStance(j), info.maxStance, ...
                        old.symmetric(j), info.symmetric); %#ok<AGROW>
                end
            end
        end
    end
    pass = mismatches == 0;
    lines = [{sprintf('Baseline comparison: %d files, %d columns, %d mismatches, %d maxStance changes', ...
        files, columns, mismatches, changes)}; {'First 20 mismatches:'}; mismatchLines; ...
        {'First 20 allowed maxStance changes:'}; changeLines];
end

function [pass, lines] = CheckParser()
    % Columns: filename, abbreviation, J, tag.
    cases = {
        'C2_HG2_H_10_20_2.mat', 'HG2', 2, 'H';
        'C0_PKIP1_10_20_0p85_ll0p7.mat', 'PKIP1', .85, '';
        'PC_10_20_2.mat', 'PC', 2, '';
        'TR-W_10_20_0p85_ll0p7.mat', 'TR-W', .85, '';
        'TL-A_10_20_2.mat', 'TL-A', 2, '';
        'PCIP_10_20_2.mat', 'PCIP', 2, '';
        'TRIP-W_10_20_0p85_ll0p7.mat', 'TRIP-W', .85, '';
        'TLIP-A_10_20_1_ll0p8.mat', 'TLIP-A', 1, ''};
    details = cell(0, 1);
    for k = 1:size(cases, 1)
        [name, abbr, J, tag] = deal(cases{k, :});
        parts = BranchNameParts(name);
        if ~parts.valid || ~strcmp(parts.abbr, abbr) || parts.J ~= J || ~strcmp(parts.tag, tag)
            details{end + 1, 1} = sprintf('  %s: valid %d, abbr %s, J %g, tag %s', ...
                name, parts.valid, parts.abbr, parts.J, parts.tag); %#ok<AGROW>
        end
    end
    invalidName = 'BD1_10_20_2_TR.mat';
    parts = BranchNameParts(invalidName);
    if parts.valid
        details{end + 1, 1} = sprintf('  %s: unexpectedly valid', invalidName);
    end
    pass = isempty(details);
    lines = [{sprintf('Branch names: %d cases, %d failures', size(cases, 1) + 1, numel(details))}; details];
end
