function [callbacks, monitor] = ContinuationMonitor(varargin)
%CONTINUATIONMONITOR Live view of a continuation run, in a window of its own.
%   CALLBACKS = ContinuationMonitor('Title', NAME) opens a window with the
%   Continuation Preview of SLIP_Quadruped_GUI (seed pair, predicted
%   solution, accepted solutions coloured by gait, in dx / dy / dphi), the
%   status of the run and Pause / Stop buttons, and returns the callbacks
%   for NumericalContinuation1D_Quadruped_v2:
%
%       run = struct('PreserveSeedOrder', true, 'DirectionCount', 1, ...
%           'ResetFigureOnStart', false, 'IlluSols', false, ...
%           'Callbacks', ContinuationMonitor('Title', 'BE ray'));
%       [results, flags, info] = NumericalContinuation1D_Quadruped_v2(X1, X2, Para, 0.05, numOPTS, run);
%
%   [CALLBACKS, MONITOR] = ContinuationMonitor(...) also returns the
%   SLIP_ContinuationMonitor_Quad (MONITOR.Preview.showOrbit(X, Para, ...)
%   previews one orbit). Name-value options: Title ('Continuation'),
%   Position ([120 120 560 640]). Closing the window stops the run.

    p = inputParser;
    p.addParameter('Title', 'Continuation');
    p.addParameter('Position', [120 120 560 640]);
    p.parse(varargin{:});
    titleText = char(string(p.Results.Title));

    fig = uifigure('Name', ['Continuation Monitor - ' titleText], 'Position', p.Results.Position);
    g = uigridlayout(fig, [1, 1]);
    g.RowHeight = {'1x'};
    g.ColumnWidth = {'1x'};
    g.Padding = SLIP_GUIStyle_Quad.Padding.Tab;
    monitor = SLIP_ContinuationMonitor_Quad(g, 1, struct('Title', titleText, ...
        'StatusHeight', 150, 'Controls', true));
    callbacks = monitor.callbacks();
end
