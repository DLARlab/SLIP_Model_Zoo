function e2path(ll, Jstart, sEnd, outFolder)
%E2PATH Diagnostic: bracket E2 along J at fixed ll, as RunE2's path jobs do.
%   e2path(LL, JSTART, SEND, OUTFOLDER) carries the stored crossing of set
%   10_20_2 to (JSTART, LL), marches toward lower J with the E2 bracket
%   options of EventMapSettings, bisects the first sign change and writes
%   E2_path_<tag>.mat, .csv and _ends.csv to OUTFOLDER.
cfg = EventMapSettings();
tag = strrep(sprintf('ll%g', ll), '.', 'p');
state0 = E2StartState('10_20_2');
[state0, carry] = E2Carry(state0, [Jstart; ll]);
fprintf('carry to (%g, %g): %s, %d steps, %.0f s\n', Jstart, ll, carry.status, carry.steps, carry.seconds);
if ~strcmp(carry.status, 'ok')
    error('e2path:Carry', 'Carry to (%g, %g) failed. %s', Jstart, ll, carry.message);
end
Para0 = state0.Para;
direction = [0; 0; 1; 0; 0; 0; 0];
path = @(s) Para0 - s*direction;
stem = fullfile(outFolder, ['E2_path_' tag]);
opts = cfg.e2Bracket;
opts.ProgressFile = [stem '.csv'];
names = {'outcome', 'crossingSpeed', 'endSpeed', 'minSpeed', 'maxSpeed', 'columns', 'flag'};
rows = cell(0, numel(names));
result = BracketEvent_Quadruped_v2(@Evaluate, state0, path, sEnd, opts);
save([stem '.mat'], 'result');
writetable(result.table, opts.ProgressFile);
ends = [result.table(:, {'s', 'J', 'll', 'g', 'status'}), cell2table(rows, 'VariableNames', names)];
writetable(ends, [stem '_ends.csv']);
disp(ends);

    function [g, state, info] = Evaluate(state, Para)
        [g, state, info] = E2Evaluate(state, Para);
        rows(end+1, :) = {string(info.outcome), info.crossingSpeed, info.endSpeed, ...
            info.minSpeed, info.maxSpeed, info.columns, string(info.flag)};
        fprintf('J=%.8g ll=%.8g g=%g %s min %.4g max %.4g (%s)\n', Para(3), Para(4), g, ...
            string(info.outcome), info.minSpeed, info.maxSpeed, string(info.message));
    end
end
