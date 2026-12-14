function parameterSet = TreeParameterSet(setName)
%TREEPARAMETERSET Parameters and reference junctions for a tree build.
%   PARAMETERSET = TreeParameterSet(SETNAME) returns the model parameters P,
%   data folder and candidate seed file for 10_20_0p85_ll0p65,
%   10_20_0p85_ll0p7, 10_20_1_ll0p8 or 10_20_2. For 10_20_2, the junction
%   and C2 speeds come from the former J = 2 entries in Comparison/tree_links.csv
%   and traces in BUILD_PLAN_Asymmetrical_Bifurcation_Tree.md. The remaining
%   sets use screening results from section 1.7 of that plan and from
%   Audit/Parameter_Selection/tree_10_20_1_ll0p8.txt. At J = 0.85,
%   BG2_H and FG2_H_end use speeds from runs with this repository's code,
%   as do the fast gallop junction GG2_H and its maximum speed GG2_H_top.
%   Both fast gallop speeds are NaN for sets without that branch.
%   C2.HG2_lowId and HG2_highId name the branches reached from BG2 and C1 BG.
%   They name the same branch when HG2 joins the two bounds. The retraction
%   limits bound the speeds of non-retracting columns. An empty HG2 limit
%   means every column retracts. HG2_lowPushSpeed and HG2_highPushSpeed give
%   the last pushing speeds and are empty for branches that end at a crossing.
%   FG2_L_retractionSpeeds gives the speed range of the retracting stretch.
%   COMPONENTCOUNT is the expected number of parts connected by certified links.
%   SEPARATE lists branches outside the tree. Each entry gives the branch id,
%   seedVariable for a seeded build, and source for a restore. The source is
%   relative to the asymmetrical-gait data folder and empty for seeded builds.
%   An empty retractionSpeeds range requires retraction in every column.
%   The branchSpeeds range gives the speed extent of a loop and is empty for
%   an open branch. Seeded open branches end at the build speed limit.
%   The gallop loop speeds come from runs with this repository's code. The
%   slow half-bound speeds come from the screening solver.

    names = {'10_20_0p85_ll0p65', '10_20_0p85_ll0p7', '10_20_1_ll0p8', '10_20_2'};
    setIndex = [];
    if (ischar(setName) && isrow(setName)) || ...
            (isstring(setName) && isscalar(setName) && ~ismissing(setName))
        setIndex = find(strcmp(setName, names), 1);
    end
    if isempty(setIndex)
        error('TreeParameterSet:UnknownSet', ...
            'Valid parameter set names are %s.', strjoin(names, ', '));
    end
    setName = names{setIndex};

    inertias = [0.85, 0.85, 1.0, 2];
    legLengths = [0.65, 0.70, 0.80, 1];
    pipHeights = [0.690, 0.748, 0.867, 1.117];
    componentCounts = [1, 1, 2, 1];
    bipPresets = ["physical", "physical", "physical", "search"];
    bipStandingEnds = [true, true, true, false];
    bip = struct('preset', bipPresets(setIndex), 'standingEnd', bipStandingEnds(setIndex));
    % Columns are in junction order A through G.
    expected = [4.898, 4.417, 6.234, 5.494, 5.265, 5.747, 6.139; ...
                4.802, 4.290, 6.143, 5.328, 5.191, 5.614, 6.056; ...
                4.652, 4.293, 6.061, 5.319, 5.042, 5.592, 5.993; ...
                4.418, 4.494, 6.035, 5.633, 4.821, 5.899, 6.123];
    speeds = expected(setIndex, :);
    junctions = struct('A', speeds(1), 'B', speeds(2), 'C', speeds(3), ...
        'D', speeds(4), 'E', speeds(5), 'F', speeds(6), 'G', speeds(7));

    c2Names = {'BG2_energy', 'BG2_period', 'HG2', 'FG2_H', 'HG2_end', ...
        'GG2', 'FG2_L', 'BG2_H', 'FG2_H_end', 'GG2_H', 'GG2_H_top', ...
        'HG2_return', 'FG2_H_return'};
    c2Expected = [0.6614, 1.8646, 3.359, 3.968, 8.649, 4.287, 3.708, 13.107, 13.220, NaN, NaN, NaN, NaN; ...
                  0.7130, 1.8690, 3.405, 4.062, 7.007, 4.387, 3.595, 14.056, 14.186, 6.027, 14.174, NaN, NaN; ...
                  0.8154, 1.9888, 2.916, 3.794, 7.242, 4.235, 3.126, 15.91, 16.077, NaN, NaN, NaN, NaN; ...
                  1.0245, 2.3401, 2.226, 2.965, 12.922, 3.713, 2.835, NaN, NaN, NaN, NaN, 0.33, 0.35];
    c2 = cell2struct(num2cell(c2Expected(setIndex, :)), c2Names, 2);
    % Each limit falls between the fastest non-retracting BG2_low seed and the next speed.
    bg2RetractionLimits = [0.11, 0.13, 0.14, 0.103];
    c2.BG2_retractionLimit = bg2RetractionLimits(setIndex);
    bg2PullingTops = {[], [], [], 1.362};
    c2.BG2_pullingTop = bg2PullingTops{setIndex};
    % Columns refer to the branch from BG2 and the one from C1 BG, respectively.
    hg2Ids = ["C2_HG", "C2_HG"; "C2_HG", "C2_HG"; "C2_HG_L", "C2_HG_H"; "C2_HG_L", "C2_HG_H"];
    hg2RetractionLimits = {[], []; 0.95, 0.95; 0.96, 0.87; [], []};
    hg2PushSpeeds = {[], []; [], []; 0.71, 0.790; [], []};
    c2.HG2_lowId = hg2Ids(setIndex, 1);
    c2.HG2_highId = hg2Ids(setIndex, 2);
    c2.HG2_lowRetractionLimit = hg2RetractionLimits{setIndex, 1};
    c2.HG2_highRetractionLimit = hg2RetractionLimits{setIndex, 2};
    c2.HG2_lowPushSpeed = hg2PushSpeeds{setIndex, 1};
    c2.HG2_highPushSpeed = hg2PushSpeeds{setIndex, 2};
    fg2LowParents = ["C2_FG_L", "C2_FG_L", "C2_FG_L", "C2_FG_H"];
    c2.FG2_L_parent = fg2LowParents(setIndex);
    fg2HighRetractionLimits = {[], [], [], 1.25};
    c2.FG2_H_retractionLimit = fg2HighRetractionLimits{setIndex};
    fg2RetractionSpeeds = {[], [], [1.417, 14.78], []};
    c2.FG2_L_retractionSpeeds = fg2RetractionSpeeds{setIndex};

    fgSlowRetractionSpeeds = {[1.2675, 2.0017], [1.3348, 2.1961], [], []};
    separate = struct('id', {}, 'seedVariable', {}, 'retractionSpeeds', {}, ...
        'branchSpeeds', {}, 'source', {});
    if ~isempty(fgSlowRetractionSpeeds{setIndex})
        separate(1) = struct('id', "C2_FG_S", 'seedVariable', 'FG2_slow', ...
            'retractionSpeeds', fgSlowRetractionSpeeds{setIndex}, 'branchSpeeds', [], 'source', '');
    end
    if setIndex == 1
        separate(2) = struct('id', "C2_HG_S", 'seedVariable', 'HG2_slow', ...
            'retractionSpeeds', [0.8146, 3.2435], 'branchSpeeds', [0.5203, 3.2435], 'source', '');
    elseif setIndex == 2
        ge2Speeds = [4.4362, 7.6026];
        separate(end+1) = struct('id', "C2_GE", 'seedVariable', 'GE2_loop', ...
            'retractionSpeeds', ge2Speeds, 'branchSpeeds', ge2Speeds, 'source', '');
    elseif setIndex == 4
        separate(1) = struct('id', "C2_FG", 'seedVariable', '', ...
            'retractionSpeeds', [], 'branchSpeeds', [], 'source', 'C2/C2_FG3_10_20_2.mat');
    end

    dataRoot = fileparts(fileparts(mfilename('fullpath')));
    seedFile = fullfile(dataRoot, 'Audit', 'Parameter_Selection', ...
        ['candidate_orbits_' setName '.mat']);
    parameterSet = struct('name', setName, ...
        'P', [10; 20; inertias(setIndex); legLengths(setIndex); 0; 0.5; 1], ...
        'folder', fullfile(dataRoot, setName), 'seedFile', seedFile, ...
        'junctions', junctions, 'pipHeight', pipHeights(setIndex), 'c2', c2, ...
        'separate', separate, 'componentCount', componentCounts(setIndex), 'bip', bip);
end
