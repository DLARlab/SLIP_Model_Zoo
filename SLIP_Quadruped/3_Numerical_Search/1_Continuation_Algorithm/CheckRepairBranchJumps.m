function CheckRepairBranchJumps()
%CHECKREPAIRBRANCHJUMPS Check stored branch jumps and in-memory repair.
%   CheckRepairBranchJumps() prints a PASS line for each of four checks and
%   stops at the first failure. Run from SLIP_Quadruped with the four code
%   folders and their subfolders on the MATLAB path.
%
%   See also BranchJumps, RepairBranchJumps_Quadruped_v2.

    modelRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    asymmetrical = fullfile(modelRoot, 'P2_All_Common_Quadrupedal_Gaits', ...
        '2_Asymmetrical_Gaits');
    holeColumn = 267;
    sectionColumn = 948;

    results = ReadResults(fullfile(asymmetrical, 'C2', 'C2_BG2_10_20_2.mat'));
    [jumps, info] = BranchJumps(results);
    holes = jumps.column(jumps.kind == "hole");
    assert(isequal(holes, holeColumn), 'CheckRepairBranchJumps:HoleClassification', ...
        'Expected only column %d to be a hole in C2_BG2_10_20_2.mat. Found %s.', ...
        holeColumn, mat2str(holes.'));
    fprintf('PASS Single hole at column %d of C2_BG2_10_20_2.mat\n', holeColumn);

    sectionResults = ReadResults(fullfile(asymmetrical, '10_20_0p85_ll0p65', ...
        'C2', 'C2_BG2_H_10_20_0p85_ll0p65.mat'));
    jumps = BranchJumps(sectionResults);
    kinds = jumps.kind(jumps.column == sectionColumn);
    assert(isequal(kinds, "section"), 'CheckRepairBranchJumps:SectionClassification', ...
        'Expected a section switch at column %d of C2_BG2_H_10_20_0p85_ll0p65.mat. Found [%s].', ...
        sectionColumn, strjoin(kinds, ', '));
    fprintf('PASS Section switch at column %d of C2_BG2_H_10_20_0p85_ll0p65.mat\n', sectionColumn);

    [repaired, report] = RepairBranchJumps_Quadruped_v2(results);
    hole = report([report.column] == holeColumn);
    assert(isscalar(hole), 'CheckRepairBranchJumps:MissingRepair', ...
        'Expected one repair report entry for column %d. Found %d.', holeColumn, numel(hole));
    assert(strcmp(hole.status, 'filled'), 'CheckRepairBranchJumps:RepairStatus', ...
        'Expected column %d to be filled. Got status "%s", flag "%s", and note "%s".', ...
        holeColumn, hole.status, hole.flag, hole.note);
    assert(hole.inserted >= 5 && hole.inserted <= 40, 'CheckRepairBranchJumps:InsertedCount', ...
        'Expected 5 to 40 inserted columns at column %d. Got %g.', holeColumn, hole.inserted);
    assert(size(repaired, 2) == size(results, 2) + hole.inserted, ...
        'CheckRepairBranchJumps:BranchLength', ...
        'Repaired branch length does not agree with the reported insertion count.');
    afterHole = holeColumn + hole.inserted + 1;
    steps = vecnorm(diff(repaired([1:13 22], 260:afterHole), 1, 2), 2, 1);
    limit = 3 * info.medianStep;
    assert(all(steps <= limit), 'CheckRepairBranchJumps:RepairedSteps', ...
        'Expected every repaired step from column 260 through %d to be at most %.9g. Maximum %.9g.', ...
        afterHole, limit, max(steps));
    jumps = BranchJumps(repaired);
    remainingHoles = jumps.column(jumps.kind == "hole");
    assert(isempty(remainingHoles), 'CheckRepairBranchJumps:RemainingHole', ...
        'Found holes at columns %s in the repaired branch.', mat2str(remainingHoles.'));
    fprintf('PASS Hole filled with %d columns, with no remaining holes\n', hole.inserted);

    smooth = results(:, 1:200);
    [repaired, report] = RepairBranchJumps_Quadruped_v2(smooth);
    assert(isequal(repaired, smooth) && isempty(report), 'CheckRepairBranchJumps:SmoothBranch', ...
        'Expected the first 200 columns to come back unchanged with an empty report.');
    fprintf('PASS First 200 columns unchanged with an empty report\n');
end

function results = ReadResults(path)
    assert(isfile(path), 'CheckRepairBranchJumps:MissingFixture', ...
        'Missing branch fixture %s.', path);
    data = load(path, 'results');
    assert(isfield(data, 'results') && size(data.results, 1) == 29, ...
        'CheckRepairBranchJumps:InvalidFixture', ...
        'Expected 29-row results in branch fixture %s.', path);
    results = data.results;
end
