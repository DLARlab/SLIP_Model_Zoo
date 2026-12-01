function varargout = AnimateSolution(source, second)
%ANIMATESOLUTION One periodic solution in motion, in a window of its own.
%   AnimateSolution(FILE, INDEX) shows column INDEX of the branch file FILE
%   (a .mat file holding RESULTS, 29xN) in the Visualization tab of
%   SLIP_Quadruped_GUI (SLIP_VisualizationTab_Quad): Playback/Record
%   (normalized stride, Run, Stop, settings for frame-by-frame plots and
%   GIF / MPEG-4 / PDF keyframe recording) above the Animation (quadruped,
%   periodic orbit) and Trajectories (torso, legs, ground reaction force)
%   tabs. AnimateSolution(RESULTS, INDEX) uses a branch matrix and
%   AnimateSolution(X, PARA) one solution (X 22x1, PARA 7x1).
%   Recordings are written to _Media/GIF, _Media/Video and _Media/Keyframes
%   next to FILE (or in the current folder; ResultFolder).
%
%   APP = AnimateSolution(...) returns a struct with Figure and Tab;
%   APP.Tab.run() plays one stride.
%
%   Example:
%       AnimateSolution('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1/C1_BE2_10_20_2.mat', 120);

    if nargin < 2, second = 1; end
    [name, index, X, Para, column, folder] = LoadSolution(source, second);

    % the tab places its plot panels itself (layout): the window must not
    % rescale them, and calls layout after a resize (as SLIP_Quadruped_GUI)
    fig = uifigure('Name', sprintf('Animate Solution - %s, solution %d', name, index), ...
        'Position', [120 60 560 900], 'AutoResizeChildren', 'off');
    tab = SLIP_VisualizationTab_Quad(fig, struct('Figure', fig, 'DataFolder', @() folder));
    fig.SizeChangedFcn = @(~, ~) tab.layout();
    fig.CloseRequestFcn = @(~, ~) Close();
    drawnow;
    tab.layout();      % panels at their size before the plots are made in them
    tab.show(name, index, X, Para, column);

    if nargout > 0
        varargout{1} = struct('Figure', fig, 'Tab', tab);
    end

    function Close()
        tab.release();
        delete(fig);
    end
end

function [name, index, X, Para, column, folder] = LoadSolution(source, second)
    folder = pwd;
    if isnumeric(source) && numel(source) == 22 && numel(second) == 7
        X = EventTimingRegulation(source(:));
        Para = second(:);
        name = 'solution';
        index = 1;
        column = [X; Para];
        return;
    end
    if isnumeric(source)
        results = source;
        name = 'branch';
    else
        file = char(string(source));
        S = load(file, 'results');
        if ~isfield(S, 'results')
            error('AnimateSolution:File', '%s holds no variable "results".', file);
        end
        results = S.results;
        [fileFolder, stem, extension] = fileparts(file);
        name = [stem extension];
        if ~isempty(fileFolder), folder = fileFolder; end
    end
    if size(results, 1) < 29
        error('AnimateSolution:Branch', 'A solution needs states, timings and parameters (29 rows).');
    end
    index = min(max(round(second), 1), size(results, 2));
    column = results(:, index);
    X = column(1:22);
    Para = column(23:29);
end
