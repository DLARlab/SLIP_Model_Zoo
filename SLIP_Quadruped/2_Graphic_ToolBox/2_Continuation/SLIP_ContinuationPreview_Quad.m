classdef SLIP_ContinuationPreview_Quad < handle
%SLIP_CONTINUATIONPREVIEW_QUAD Preview of a continuation run: orbit, branch, predictor.
%   VIEW = SLIP_ContinuationPreview_Quad(AXES) draws the same picture on
%   every axes in AXES (axes or uiaxes; more can be added with
%   VIEW.addAxes(AX)):
%       VIEW.showOrbit(X, PARA, TITLE, COLOR, ANIMATE)
%           the periodic orbit X (with PARA) in (dx, dy, dphi), simulated by
%           Quadrupedal_ZeroFun_v2, with a point of colour COLOR moving
%           along it (ANIMATE, default true) or placed at its end
%       VIEW.showBranch(RESULTS, TITLE, PREDICTED)
%           the solutions of a branch (columns of RESULTS) in (dx, dy,
%           dphi), side view, coloured by gait; PREDICTED (optional, 22x1
%           or longer) is marked as 'Predicted Solution'
%       VIEW.showPredicted(RESULTS, PREDICTED, TITLE)
%           remember PREDICTED and show it with the branch
%       VIEW.clearPredictor()   remove the predictor mark
%       VIEW.reset(TITLE)       empty axes
%   VIEW.PredictedSolution is the last predicted solution ([] after
%   clearPredictor). SLIP_ContinuationMonitor_Quad shows a view with a
%   status line; NumericalContinuation1D_Quadruped_v2 reports the states.

    properties
        Axes = gobjects(0)
        PredictedSolution = []
    end

    methods
        function obj = SLIP_ContinuationPreview_Quad(axesHandles)
            if nargin >= 1
                for i = 1:numel(axesHandles)
                    obj.addAxes(axesHandles(i));
                end
            end
        end

        function addAxes(obj, ax)
            SLIP_ContinuationPreview_Quad.Configure(ax, 'Orbit Preview');
            obj.Axes(end + 1) = ax;
        end

        function reset(obj, titleText)
            if nargin < 2
                titleText = 'Orbit Preview';
            end
            for i = 1:numel(obj.Axes)
                if isgraphics(obj.Axes(i))
                    SLIP_ContinuationPreview_Quad.Configure(obj.Axes(i), titleText);
                    hold(obj.Axes(i), 'off');
                end
            end
        end

        function showOrbit(obj, X, Para, titleText, gaitColor, animatePreview)
            if nargin < 5 || isempty(gaitColor)
                gaitColor = [0 0.4470 0.7410];
            end
            if nargin < 6
                animatePreview = true;
            end
            try
                [~, ~, Y] = Quadrupedal_ZeroFun_v2(X, Para, 'skipSolve');
            catch
                obj.reset('Orbit Preview');
                return;
            end
            if isempty(Y) || size(Y, 2) < 6
                obj.reset('Orbit Preview');
                return;
            end

            xVals = Y(:, 2);
            yVals = Y(:, 4);
            zVals = Y(:, 6);
            xlo = min(xVals); xhi = max(xVals);
            ylo = min(yVals); yhi = max(yVals);
            zlo = min(zVals); zhi = max(zVals);
            xpad = max(0.1 * max(xhi - xlo, eps), 0.01);
            ypad = max(0.1 * max(yhi - ylo, eps), 0.01);
            zpad = max(0.1 * max(zhi - zlo, eps), 0.02);

            movingPoints = gobjects(0);
            for i = 1:numel(obj.Axes)
                ax = obj.Axes(i);
                if ~isgraphics(ax)
                    continue;
                end
                SLIP_ContinuationPreview_Quad.Configure(ax, titleText);
                hold(ax, 'on');
                plot3(ax, xVals, yVals, zVals, 'k-', 'LineWidth', 1.5);
                fill3(ax, ...
                    [xlo - xpad, xhi + xpad, xhi + xpad, xlo - xpad], ...
                    [0, 0, 0, 0], ...
                    [zlo - zpad, zlo - zpad, zhi + zpad, zhi + zpad], ...
                    [0.7 0.7 0.7], 'FaceAlpha', 0.2, 'EdgeColor', 'none');
                movingPoints(end + 1) = scatter3(ax, xVals(1), yVals(1), zVals(1), 100, ... %#ok<AGROW>
                    'filled', 'MarkerEdgeColor', [0 0 0], 'MarkerFaceColor', gaitColor);
                ax.XLim = [xlo - xpad, xhi + xpad];
                ax.YLim = [ylo - ypad, yhi + ypad];
                ax.ZLim = [zlo - zpad, zhi + zpad];
                hold(ax, 'off');
            end

            if animatePreview
                animateIdx = unique(round(linspace(1, numel(xVals), min(numel(xVals), 60))));
                for k = 1:numel(animateIdx)
                    for i = 1:numel(movingPoints)
                        % one set call: a timer (e.g. branch playback) may
                        % redraw the preview and delete these points in drawnow
                        if isgraphics(movingPoints(i))
                            try
                                set(movingPoints(i), 'XData', xVals(animateIdx(k)), ...
                                    'YData', yVals(animateIdx(k)), 'ZData', zVals(animateIdx(k)));
                            catch
                            end
                        end
                    end
                    drawnow limitrate;
                end
            else
                finalIdx = numel(xVals);
                for i = 1:numel(movingPoints)
                    if isgraphics(movingPoints(i))
                        movingPoints(i).XData = xVals(finalIdx);
                        movingPoints(i).YData = yVals(finalIdx);
                        movingPoints(i).ZData = zVals(finalIdx);
                    end
                end
                drawnow limitrate;
            end
        end

        function showBranch(obj, branchResults, titleText, extraSolution)
            if isempty(branchResults) || size(branchResults, 1) < 5
                return;
            end
            if nargin < 4
                extraSolution = [];
            end
            xValues = branchResults(1, :);
            yValues = branchResults(3, :);
            zValues = branchResults(5, :);
            limitXValues = xValues;
            limitYValues = yValues;
            limitZValues = zValues;
            hasExtraSolution = isnumeric(extraSolution) && numel(extraSolution) >= 5;
            if hasExtraSolution
                extraSolution = extraSolution(:);
                limitXValues(end + 1) = extraSolution(1);
                limitYValues(end + 1) = extraSolution(3);
                limitZValues(end + 1) = extraSolution(5);
            end
            markerColors = SLIP_ContinuationPreview_Quad.MarkerColors(branchResults);

            for i = 1:numel(obj.Axes)
                previewAxes = obj.Axes(i);
                if ~isgraphics(previewAxes)
                    continue;
                end
                branchLine = findobj(previewAxes, 'Tag', 'ContinuationPreviewBranchLine');
                solutionMarkers = findobj(previewAxes, 'Tag', 'ContinuationPreviewSolutionMarkers');
                if isempty(branchLine) || isempty(solutionMarkers)
                    SLIP_ContinuationPreview_Quad.Configure(previewAxes, titleText);
                    hold(previewAxes, 'on');
                    plot3(previewAxes, xValues, yValues, zValues, '-', ...
                        'Color', [0.25 0.25 0.25], 'LineWidth', 1.5, ...
                        'Tag', 'ContinuationPreviewBranchLine');
                    scatter3(previewAxes, xValues, yValues, zValues, 42, markerColors, ...
                        'filled', 'MarkerEdgeColor', [0.15 0.15 0.15], ...
                        'Tag', 'ContinuationPreviewSolutionMarkers');
                    hold(previewAxes, 'off');
                else
                    branchLine = branchLine(1);
                    solutionMarkers = solutionMarkers(1);
                    branchLine.XData = xValues;
                    branchLine.YData = yValues;
                    branchLine.ZData = zValues;
                    solutionMarkers.XData = xValues;
                    solutionMarkers.YData = yValues;
                    solutionMarkers.ZData = zValues;
                    solutionMarkers.CData = markerColors;
                end
                previewAxes.XLim = SLIP_ContinuationPreview_Quad.ExpandedLimits(limitXValues);
                previewAxes.YLim = SLIP_ContinuationPreview_Quad.ExpandedLimits(limitYValues, 0);
                previewAxes.ZLim = SLIP_ContinuationPreview_Quad.ExpandedLimits(limitZValues, NaN, 0.15);
                previewAxes.Title.String = titleText;
                view(previewAxes, [0 0]);
                if hasExtraSolution
                    SLIP_ContinuationPreview_Quad.ShowPredictor(previewAxes, extraSolution);
                end
            end
            drawnow limitrate;
        end

        function showPredicted(obj, branchResults, predictedSolution, titleText)
            obj.PredictedSolution = predictedSolution(:);
            obj.showBranch(branchResults, titleText, obj.PredictedSolution);
        end

        function clearPredictor(obj)
            obj.PredictedSolution = [];
            for i = 1:numel(obj.Axes)
                if ~isgraphics(obj.Axes(i))
                    continue;
                end
                delete(findobj(obj.Axes(i), 'Tag', 'ContinuationPreviewPredictorMarker'));
                delete(findobj(obj.Axes(i), 'Tag', 'ContinuationPreviewPredictorText'));
            end
        end
    end

    methods (Static)
        function Configure(axHandle, titleText)
            cla(axHandle);
            axHandle.Title.String = titleText;
            axHandle.XLabel.String = '$\dot{q}_x$';
            axHandle.YLabel.String = '$\dot{q}_y$';
            axHandle.ZLabel.String = '$\dot{q}_{pitch}$';
            axHandle.XLabel.Interpreter = 'latex';
            axHandle.YLabel.Interpreter = 'latex';
            axHandle.ZLabel.Interpreter = 'latex';
            axHandle.View = [45, 30];
            grid(axHandle, 'on');
            hold(axHandle, 'off');
        end

        function ShowPredictor(previewAxes, predictedSolution)
            predictorMarker = findobj(previewAxes, 'Tag', 'ContinuationPreviewPredictorMarker');
            predictorText = findobj(previewAxes, 'Tag', 'ContinuationPreviewPredictorText');
            if isempty(predictorMarker)
                hold(previewAxes, 'on');
                predictorMarker = scatter3(previewAxes, predictedSolution(1), ...
                    predictedSolution(3), predictedSolution(5), 42, ...
                    'MarkerEdgeColor', [0 0 0], ...
                    'MarkerFaceColor', 'none', ...
                    'LineWidth', 1.25, ...
                    'Tag', 'ContinuationPreviewPredictorMarker');
                hold(previewAxes, 'off');
            else
                predictorMarker = predictorMarker(1);
                predictorMarker.XData = predictedSolution(1);
                predictorMarker.YData = predictedSolution(3);
                predictorMarker.ZData = predictedSolution(5);
            end
            labelPosition = SLIP_ContinuationPreview_Quad.PredictorTextPosition(predictedSolution, previewAxes);
            if isempty(predictorText)
                text(previewAxes, labelPosition(1), labelPosition(2), ...
                    labelPosition(3), 'Predicted Solution', ...
                    'Color', [0 0 0], ...
                    'HorizontalAlignment', 'left', ...
                    'VerticalAlignment', 'bottom', ...
                    'Clipping', 'off', ...
                    'Tag', 'ContinuationPreviewPredictorText');
            else
                predictorText = predictorText(1);
                predictorText.Position = labelPosition;
            end
            try
                uistack(predictorMarker, 'top');
            catch
            end
        end

        function labelPosition = PredictorTextPosition(predictedSolution, previewAxes)
            xSpan = diff(previewAxes.XLim);
            zSpan = diff(previewAxes.ZLim);
            if ~(isfinite(xSpan) && xSpan > 0)
                xSpan = 1;
            end
            if ~(isfinite(zSpan) && zSpan > 0)
                zSpan = 1;
            end
            labelPosition = [predictedSolution(1) + 0.02 * xSpan, ...
                predictedSolution(3), predictedSolution(5) + 0.03 * zSpan];
        end

        function markerColors = MarkerColors(branchResults)
            markerColors = repmat([0 0.4470 0.7410], size(branchResults, 2), 1);
            for idx = 1:size(branchResults, 2)
                try
                    [~, ~, markerColor, ~] = Gait_Identification(branchResults(1:22, idx));
                    markerColors(idx, :) = markerColor;
                catch
                end
            end
        end

        function limits = ExpandedLimits(values, referenceValue, paddingFraction)
            values = values(isfinite(values));
            if nargin < 3 || ~isfinite(paddingFraction) || paddingFraction <= 0
                paddingFraction = 0.1;
            end
            includeReference = nargin >= 2 && isfinite(referenceValue);
            if includeReference
                values = [values(:); referenceValue];
            end
            if isempty(values)
                limits = [-1 1];
                return;
            end
            minValue = min(values);
            maxValue = max(values);
            span = maxValue - minValue;
            if span < eps
                padding = max(0.1, paddingFraction * max(abs(minValue), 1));
            else
                padding = max(paddingFraction * span, 1e-6);
            end
            limits = [minValue - padding, maxValue + padding];
        end
    end
end
