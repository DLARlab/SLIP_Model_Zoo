function varargout = OscillatorPlot(source, index)
%OSCILLATORPLOT Leg cycles along a branch, in a window of its own.
%   OscillatorPlot(FILE) opens the branch file FILE (a .mat file holding
%   RESULTS, 29xN) in the Oscillator Plot view of SLIP_Quadruped_GUI: the
%   Play and Control panel plays along the branch, the four leg cycles show
%   the footfall phases of the current column (SLIP_Oscillator_Quad).
%   OscillatorPlot(RESULTS) does the same for a branch matrix (22xN or more).
%   OscillatorPlot(..., INDEX) starts at column INDEX (default 1).
%   APP = OscillatorPlot(...) returns a struct with Figure, Tab
%   (SLIP_OscillatorTab_Quad), Player (SLIP_BranchPlayer_Quad) and
%   Show(INDEX). A GIF recorded with the settings button is written to the
%   _Media subfolder next to FILE (or of the current folder; ResultFolder).
%
%   Example:
%       OscillatorPlot('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/C1/C1_BE2_10_20_2.mat', 120);

    if nargin < 2 || isempty(index), index = 1; end
    [results, name, folder] = LoadBranch(source);
    count = size(results, 2);

    fig = uifigure('Name', ['Oscillator Plot - ' name], 'Position', [100 100 460 640]);
    player = SLIP_BranchPlayer_Quad(struct( ...
        'CountFcn', @() count, ...
        'StartFcn', @() Started(), ...
        'StepFcn', @(k) Show(k), ...
        'FrameFcn', @() Frame(), ...
        'StopFcn', @(completed, wasPlaying) Stopped(completed, wasPlaying), ...
        'ErrorFcn', @(message) uialert(fig, message, 'Oscillator Playback Error')), ...
        struct('Name', 'Oscillator playback'));
    tab = SLIP_OscillatorTab_Quad(fig, struct( ...
        'IndexFcn', @(value) Show(value), ...
        'SpeedFcn', @(value) player.setSpeed(value), ...
        'PlayFcn', @() Play(), ...
        'PauseFcn', @() player.stop(false), ...
        'ResetFcn', @() Reset()), struct('Speed', player.Speed));
    fig.CloseRequestFcn = @(~, ~) Close();
    tab.clear();
    Show(index);

    if nargout > 0
        varargout{1} = struct('Figure', fig, 'Tab', tab, 'Player', player, 'Show', @(k) Show(k));
    end

    function Show(k)
        k = min(max(round(k), 1), count);
        player.setIndex(k);
        solution = results(:, k);
        if any(~isfinite(solution(14:22))) || solution(22) <= 0
            tab.clear();
        else
            tab.show(solution, k, count);
        end
        Refresh();
    end

    function Refresh()
        playing = player.Playing;
        tab.setControls(SLIP_GUIStyle_Quad.OnOff(~playing), SLIP_GUIStyle_Quad.OnOff(~playing), SLIP_GUIStyle_Quad.OnOff(playing), 'on', SLIP_GUIStyle_Quad.OnOff(~playing));
    end

    function Play()
        tab.beginRecording(folder);
        player.play();
    end

    function Started()
        Refresh();
        Show(player.Index);
    end

    function Frame()
        tab.appendFrame(player.period());
    end

    function Stopped(completed, wasPlaying)
        if ~isgraphics(fig), return; end
        Refresh();
        gifPath = tab.endRecording(wasPlaying);
        if ~isempty(gifPath)
            if completed, fprintf('Oscillator GIF saved: %s\n', gifPath);
            else, fprintf('Partial oscillator GIF saved: %s\n', gifPath); end
        end
    end

    function Reset()
        player.stop(false);
        Show(1);
    end

    function Close()
        player.stop(false);
        delete(player);
        delete(fig);
    end
end

function [results, name, folder] = LoadBranch(source)
    folder = pwd;
    if isnumeric(source)
        results = source;
        name = 'branch';
    else
        file = char(string(source));
        S = load(file, 'results');
        if ~isfield(S, 'results')
            error('OscillatorPlot:File', '%s holds no variable "results".', file);
        end
        results = S.results;
        [fileFolder, stem] = fileparts(file);
        name = stem;
        if ~isempty(fileFolder), folder = fileFolder; end
    end
    if size(results, 1) < 22 || isempty(results)
        error('OscillatorPlot:Branch', 'A branch needs 22 or more rows (states 1-13, timings 14-22).');
    end
end

