function sets = SymSets()
%SYMSETS Parameter sets and seed recipes in prerequisite build order.
%   SETS = SymSets() returns the four sets with their parameters, output
%   folders, and one branch recipe per computed gait component.

    root = fileparts(fileparts(mfilename('fullpath')));
    legacy = fullfile(root, 'Legacy_S1');
    names = {'10_20_2', '10_20_1_ll0p8', '10_20_0p85_ll0p7', '10_20_0p85_ll0p65'};
    parameters = [10 20 2    1    0 0.5 1;
                  10 20 1    0.8  0 0.5 1;
                  10 20 0.85 0.7  0 0.5 1;
                  10 20 0.85 0.65 0 0.5 1];
    for j = numel(names):-1:1
        sets(j) = struct('name', names{j}, 'P', parameters(j, :), ...
            'folder', fullfile(root, names{j}), 'branches', []);
    end

    noMoves = struct('parameter', {}, 'index', {}, 'from', {}, 'target', {}, 'steps', {});
    sets(1).branches = [ ...
        Recipe('PC', 'PC', 3.0, fullfile(legacy, 'Pace_10_20_2.mat'), '', noMoves), ...
        Recipe('TL', 'symmetric', 5.0, fullfile(legacy, 'Tolt_10_20_2.mat'), '', noMoves)];

    moves = Move('j', 3, 2, 1, 20);
    sets(2).branches = [ ...
        Recipe('PC-W', 'PC', 0.4, fullfile(legacy, 'Pace', 'll', 'BD1_10_20_2_PC-W_0.8.mat'), '', moves), ...
        Recipe('PC', 'PC', 3.0, fullfile(legacy, 'Pace', 'll', 'BD1_10_20_2_PC_0.8.mat'), '', moves), ...
        Recipe('TL', 'symmetric', 5.0, fullfile(legacy, 'Tolt', 'll', 'BD1_10_20_2_TL_0.8.mat'), '', moves)];

    sets(3).branches = FromPrevious(sets(2), ...
        [Move('j', 3, 1, 0.85, 20), Move('ll', 4, 0.8, 0.7, 10)]);
    sets(4).branches = FromPrevious(sets(3), Move('ll', 4, 0.7, 0.65, 10));
end

function recipe = Recipe(id, gaitClass, seedSpeed, sourceFile, sourceSet, moves)
    recipe = struct('id', id, 'gaitClass', gaitClass, 'seedSpeed', seedSpeed, ...
        'sourceFile', sourceFile, 'sourceSet', sourceSet, 'moves', moves);
end

function move = Move(parameter, index, from, target, steps)
    move = struct('parameter', parameter, 'index', index, 'from', from, ...
        'target', target, 'steps', steps);
end

function recipes = FromPrevious(previous, moves)
    recipes = previous.branches;
    for j = 1:numel(recipes)
        file = [recipes(j).id '_' previous.name '.mat'];
        recipes(j).sourceFile = fullfile(previous.folder, 'S1', file);
        recipes(j).sourceSet = previous.name;
        recipes(j).moves = moves;
    end
end
