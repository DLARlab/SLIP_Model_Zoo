function PlotEventMap(cfg)
%PLOTEVENTMAP Draw the BG2 event curves in the J-ll plane.
%   PlotEventMap(CFG) overlays the tree's BG2 descent boundary, its
%   straight-path brackets and negative-end outcomes, the low-speed BG2
%   junction, the BG2 fore-daughter traces by seed with their lost endpoints
%   and outcomes, and the built tree sets. It writes Event_map.png and
%   Event_map.pdf to CFG.outFolder using an invisible figure.
%   It uses E2 progress CSVs when the corresponding MAT files are missing.
%
%   See also EventMapSettings, RunE1, RunE2, TraceEventCurve_Quadruped_v2.

    [main, outcomes] = ReadCurves(cfg.outFolder, 'E1_main_curve', []);
    lowSpeed = ReadCurves(cfg.outFolder, 'E1_curve', cfg.traceSpeed);
    paths = ReadPathMidpoints(cfg.outFolder, 'E1_main_path', cfg.mainPaths);
    [e2, e2Stops] = ReadE2Curves(cfg.outFolder, cfg.e2CurveSeeds);
    e2Paths = ReadPathMidpoints(cfg.outFolder, 'E2_path', cfg.e2Paths);
    [fast, returned] = ReadE2Points(cfg.outFolder);
    textColor = [25 25 25]/255;
    gray = [135 135 135]/255;
    dark = [29 47 60]/255;
    blue = [37 125 224]/255;
    orange = [200 85 27]/255;
    xLimits = [0.65 max(cfg.curve.Bounds(1,2), cfg.e2Curve.Bounds(1,2))];
    yLimits = [min(cfg.curve.Bounds(2,1), cfg.e2Curve.Bounds(2,1)), ...
        max(cfg.curve.Bounds(2,2) + 0.02, cfg.e2Curve.Bounds(2,2))];
    xGap = 0.02*diff(xLimits);

    fig = figure('Visible', 'off', 'Units', 'inches', 'Position', [1 1 7 5.5], 'Color', 'w');
    closeFigure = onCleanup(@() close(fig));
    ax = axes(fig, 'XLim', xLimits, 'YLim', yLimits, 'GridAlpha', 0.15, ...
        'Box', 'off', 'FontSize', 11, 'TickDir', 'out', 'Color', 'w', ...
        'XColor', textColor, 'YColor', textColor);
    hold(ax, 'on');
    grid(ax, 'on');
    xlabel(ax, 'J');
    ylabel(ax, 'll (leg length)');

    if ~isempty(main) && main(end,2) > main(1,2)
        left = xLimits(1);
        patch(ax, [main(:,1); left; left], [main(:,2); main(end,2); main(1,2)], blue, ...
            'FaceAlpha', 0.10, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    end
    if ~isempty(lowSpeed)
        plot(ax, lowSpeed(:,1), lowSpeed(:,2), '--', 'Color', gray, 'LineWidth', 1, ...
            'DisplayName', 'junction of low-speed BG2 orbits (11a.2)');
    end
    if ~isempty(main)
        plot(ax, main(:,1), main(:,2), '-', 'Color', dark, 'LineWidth', 1.8, ...
            'DisplayName', 'tree''s BG2 reaches BIP pushing (left)');
    end
    joins = outcomes == "joins";
    if any(joins)
        plot(ax, main(joins,1), main(joins,2), 'o', 'MarkerSize', 4, ...
            'MarkerEdgeColor', dark, 'MarkerFaceColor', 'w', ...
            'DisplayName', 'a leg pulls on the way down');
    end
    folds = outcomes == "folds";
    if any(folds)
        plot(ax, main(folds,1), main(folds,2), '^', 'MarkerSize', 4, ...
            'MarkerEdgeColor', dark, 'MarkerFaceColor', dark, ...
            'DisplayName', 'turns back before BIP');
    end
    if ~isempty(paths)
        plot(ax, paths(:,1), paths(:,2), 's', 'MarkerSize', 7, ...
            'MarkerEdgeColor', 'w', 'MarkerFaceColor', blue, ...
            'DisplayName', 'tree BG2 path brackets');
    end
    e2 = e2(~cellfun(@isempty, e2));
    for i = 1:numel(e2)
        xy = e2{i};
        curveLine = plot(ax, xy(:,1), xy(:,2), '-', 'Color', orange, 'LineWidth', 1.8);
        if i == 1
            curveLine.DisplayName = 'E2: BG2''s fore daughter returns to a bound (inside)';
        else
            curveLine.HandleVisibility = 'off';
        end
    end
    if ~isempty(e2Paths)
        plot(ax, e2Paths(:,1), e2Paths(:,2), 's', 'MarkerSize', 7, ...
            'MarkerEdgeColor', 'w', 'MarkerFaceColor', orange, ...
            'DisplayName', 'E2 path brackets');
    end
    if ~isempty(fast)
        plot(ax, fast(:,1), fast(:,2), 'o', 'MarkerSize', 7, ...
            'MarkerEdgeColor', orange, 'MarkerFaceColor', orange, ...
            'DisplayName', 'E2 point: FG3');
    end
    if ~isempty(returned)
        plot(ax, returned(:,1), returned(:,2), 'o', 'MarkerSize', 7, ...
            'MarkerEdgeColor', orange, 'MarkerFaceColor', 'none', ...
            'DisplayName', 'E2 point: returns');
    end
    if ~isempty(e2Stops)
        plot(ax, e2Stops(:,1), e2Stops(:,2), 'x', 'Color', orange, ...
            'MarkerSize', 8, 'LineWidth', 1.5, ...
            'DisplayName', 'E2 trace stops (sharp turn)');
    end

    if ~isempty(cfg.sets)
        plot(ax, [cfg.sets.J], [cfg.sets.ll], 'o', 'MarkerSize', 8, ...
            'MarkerEdgeColor', textColor, 'MarkerFaceColor', textColor, ...
            'DisplayName', 'built tree sets (J, ll)');
        for i = 1:numel(cfg.sets)
            paramSet = cfg.sets(i);
            label = sprintf('(%.2f, %.2f)', paramSet.J, paramSet.ll);
            text(ax, paramSet.J-xGap, paramSet.ll, label, 'Color', textColor, ...
                'FontSize', 10, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle');
        end
    end

    legend(ax, 'Location', 'southeast', 'Box', 'off', 'FontSize', 9, 'TextColor', textColor);
    title(ax, 'E1 and E2 in the (J, ll) plane, kl 10, ks 20', 'Color', textColor);
    exportgraphics(fig, fullfile(cfg.outFolder, 'Event_map.png'), 'Resolution', 300);
    exportgraphics(fig, fullfile(cfg.outFolder, 'Event_map.pdf'), 'ContentType', 'vector');
end

function [xy, outcomes] = ReadCurves(outFolder, stem, traceSpeed)
    directions = {'down', 'up'};
    points = repmat({zeros(0,2)}, size(directions));
    endOutcomes = repmat({strings(0,1)}, size(directions));
    for i = 1:numel(directions)
        file = fullfile(outFolder, [stem '_' directions{i} '.mat']);
        if ~isfile(file)
            warning('PlotEventMap:MissingCurve', 'Skipping missing curve %s.', file);
            continue;
        end
        item = load(file, 'curve');
        curve = item.curve;
        if ~isempty(traceSpeed) && (~isfield(curve, 'speed') || ~isequal(curve.speed, traceSpeed))
            warning('PlotEventMap:CurveSpeed', 'Skipping %s, expected mean speed %g.', file, traceSpeed);
            continue;
        end
        points{i} = curve.points{:,{'J','ll'}};
        if isempty(traceSpeed)
            outcomes = strings(height(curve.points),1);
            for k = 1:numel(curve.ends)
                hi = curve.ends(k).hi;
                if hi.g < 0, outcomes(k) = hi.info.outcome; end
            end
            endOutcomes{i} = outcomes;
        elseif strcmp(directions{i}, 'down')
            points{i} = flipud(points{i});
        end
    end

    xy = vertcat(points{:});
    outcomes = vertcat(endOutcomes{:});
    [xy, index] = unique(xy, 'rows', 'stable');
    if ~isempty(outcomes)
        [xy, order] = sortrows(xy, 2);
        outcomes = outcomes(index(order));
    end
end

function xy = ReadPathMidpoints(outFolder, stem, paths)
    xy = NaN(numel(paths),2);
    for i = 1:numel(paths)
        file = fullfile(outFolder, [stem '_' paths(i).name '.mat']);
        if ~isfile(file)
            warning('PlotEventMap:MissingBracket', 'Skipping missing bracket %s.', file);
            continue;
        end
        item = load(file, 'result');
        result = item.result;
        if isempty(result.lo) || isempty(result.hi)
            warning('PlotEventMap:PathStatus', ...
                'Skipping %s with bracket status %s.', file, result.status);
            continue;
        end
        xy(i,:) = result.ParaEvent(3:4).';
    end
    xy = xy(all(isfinite(xy),2),:);
end

function [xy, stops] = ReadE2Curves(outFolder, seeds)
    directions = {'down', 'up'};
    xy = cell(size(seeds));
    stops = repmat({zeros(0,2)}, numel(directions), numel(seeds));
    for i = 1:numel(seeds)
        suffix = '';
        if i > 1, suffix = ['_' seeds{i}]; end
        points = {zeros(0,2), zeros(0,2)};
        closed = false(1,2);
        for j = 1:numel(directions)
            stem = fullfile(outFolder, ['E2_curve_' directions{j} suffix]);
            file = [stem '.mat'];
            if ~isfile(file)
                progressFile = [stem '.csv'];
                if isfile(progressFile)
                    progress = readtable(progressFile);
                    points{j} = progress{:,{'J','ll'}};
                    warning('PlotEventMap:ProgressOnly', 'Using curve progress from %s.', progressFile);
                else
                    warning('PlotEventMap:MissingCurve', 'Skipping missing curve %s.', file);
                end
                continue;
            end
            item = load(file, 'curve');
            points{j} = item.curve.points{:,{'J','ll'}};
            closed(j) = strcmp(item.curve.status, 'closed');
            if strcmp(item.curve.status, 'lost') && ~isempty(points{j})
                stops{j,i} = points{j}(end,:);
            end
        end
        down = flipud(points{1});
        up = points{2};
        % A closed trace already covers the loop in branch order.
        if closed(2)
            xy{i} = [up; up(1,:)];
        elseif closed(1)
            xy{i} = [down; down(1,:)];
        else
            % Both directions begin at the common seed bracket.
            if ~isempty(down) && ~isempty(up) && isequal(down(end,:), up(1,:))
                up(1,:) = [];
            end
            xy{i} = [down; up];
        end
    end
    stops = vertcat(stops{:});
end

function [fast, returned] = ReadE2Points(outFolder)
    fast = zeros(0,2);
    returned = zeros(0,2);
    file = fullfile(outFolder, 'E2_points.csv');
    if ~isfile(file)
        warning('PlotEventMap:MissingPoints', 'Skipping missing points %s.', file);
        return;
    end
    points = readtable(file, 'TextType', 'string');
    ok = string(points.status) == "ok";
    outcome = string(points.outcome);
    fast = points{ok & outcome == "FG3", {'J','ll'}};
    returned = points{ok & ismember(outcome, ["FG2","other"]), {'J','ll'}};
end
