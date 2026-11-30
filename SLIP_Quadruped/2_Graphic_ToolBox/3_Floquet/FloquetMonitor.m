function [run, monitor] = FloquetMonitor(varargin)
%FLOQUETMONITOR Live view of a Floquet analysis, in a window of its own.
%   RUN = FloquetMonitor('Title', NAME) opens a window that follows
%   FloquetAnalysis_Quadruped_v2 point by point (multipliers of the last
%   column, distance to +1 and to the unit circle, status, Pause / Stop)
%   and shows the result with its crossings when the run finishes. RUN
%   holds the Callbacks and ControlCallback; add other run options to it:
%
%       run = FloquetMonitor('Title', 'BE');
%       run.OutputFile = 'BE_floquet.mat';
%       [F, flags, info] = FloquetAnalysis_Quadruped_v2(results, [], [], run);
%
%   [RUN, MONITOR] = FloquetMonitor(...) also returns the
%   SLIP_FloquetMonitor_Quad (MONITOR.Result is the analysis once finished).
%   Name-value options: Title ('Floquet analysis'), Position
%   ([140 100 520 720]). Closing the window stops the run.

    p = inputParser;
    p.addParameter('Title', 'Floquet analysis');
    p.addParameter('Position', [140 100 520 720]);
    p.parse(varargin{:});
    titleText = char(string(p.Results.Title));

    fig = uifigure('Name', ['Floquet Monitor - ' titleText], 'Position', p.Results.Position);
    g = uigridlayout(fig, [1, 1]);
    g.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
    monitor = SLIP_FloquetMonitor_Quad(g, 1, struct('Title', titleText));
    run = monitor.runOptions();
end
