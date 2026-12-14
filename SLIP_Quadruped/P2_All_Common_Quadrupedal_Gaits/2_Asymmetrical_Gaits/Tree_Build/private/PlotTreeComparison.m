function PlotTreeComparison(fig, sets, junctions)
%PLOTTREECOMPARISON Draw both continua and two views relative to BG2 for each set.
%   The BG2 views show the nearby junctions and low-speed branches for the
%   four tree sets. For BG2 with a low-speed fold, differences use the
%   rising arc after the fold.
%   SETS gives the folders, branch paths, leg lengths and panel titles.
%   JUNCTIONS gives the marks and continuum of each link, and the measured
%   speed and energy for each set. Missing measurements are NaN.
%   E is the energy and v is the mean speed, both dimensionless.

    setCount = numel(sets);
    style = PlotSettings(setCount);
    theme(fig, 'light');
    set(fig, 'Units', 'inches', 'Position', [0.5 0.5 style.figureSize], 'Color', 'w');
    plotRows = style.rows;
    rowCount = height(plotRows);
    tiles = tiledlayout(fig, rowCount, setCount, 'TileSpacing', 'compact', 'Padding', 'compact');
    panels = gobjects(rowCount, setCount);
    energyRange = repmat([Inf, -Inf], rowCount, 1);
    legendColours = NaN(numel(style.patterns), 3);
    bg2Curves = cell(rowCount, setCount);

    for k = 1:setCount
        setInfo = sets(k);
        branches = MeasureBranches(setInfo, plotRows.continuum);
        for row = 1:rowCount
            rowInfo = plotRows(row, :);
            if rowInfo.relativeToBG2
                bg2Curves{row, k} = BG2Stretch(branches, setInfo, ...
                    rowInfo.speedLimits, style.bg2SpeedMargin);
            end
            ax = nexttile(tiles, (row-1)*setCount + k);
            panels(row, k) = ax;
            hold(ax, 'on');
            set(ax, 'Box', 'off', 'FontSize', style.fontSize, 'GridAlpha', style.gridAlpha, ...
                'XLim', rowInfo.speedLimits);
            grid(ax, 'on');

            if rowInfo.showBGReference
                % The C1 bound gives a reference curve in the C2 overview.
                bg = branches([branches.path] == setInfo.bgBranch);
                if ~isempty(bg)
                    plot(ax, bg.speed, bg.excess, '-', 'Color', style.grey, ...
                        'LineWidth', style.referenceWidth);
                    energyRange(row, :) = IncludeVisibleEnergy(energyRange(row, :), ...
                        bg.speed, bg.excess, rowInfo.speedLimits);
                end
            end

            for branch = branches([branches.continuum] == rowInfo.continuum)
                excess = PanelEnergy(branch.excess, branch.speed, rowInfo.relativeToBG2, bg2Curves{row, k});
                includePattern = rowInfo.excludeFromLimits == "" || branch.pattern ~= rowInfo.excludeFromLimits;
                if isnan(rowInfo.energyLimits(1)) && includePattern
                    energyRange(row, :) = IncludeVisibleEnergy(energyRange(row, :), ...
                        branch.speed, excess, rowInfo.speedLimits);
                end
                DrawBranch(ax, branch, excess, style);
                family = find(branch.pattern == style.patterns, 1);
                if ~isempty(family)
                    legendColours(family, :) = branch.colour;
                end
            end
        end
        title(panels(1, k), setInfo.title, 'FontSize', style.fontSize);
    end

    for row = 1:rowCount
        rowInfo = plotRows(row, :);
        limits = rowInfo.energyLimits;
        if isnan(limits(1))
            bounds = energyRange(row, :);
            assert(all(isfinite(bounds)), 'CompareTrees:NoVisibleBranches', ...
                'No branch data inside the speed limits for continuum C%d.', rowInfo.continuum);
            span = diff(bounds);
            if span == 0
                span = max(1, abs(bounds(1)));
            end
            limits = bounds + [-1 1]*style.energyMargin*span;
        end
        set(panels(row, :), 'YLim', limits);
        ylabel(panels(row, 1), cellstr(rowInfo.label), 'FontSize', style.fontSize);
    end
    % The bottom axes label sits above the legend's south tile.
    xlabel(panels(end, ceil(setCount/2)), 'Mean speed', 'FontSize', style.fontSize);
    DrawLegend(panels(1, 1), legendColours, style);
    drawnow;

    for k = 1:setCount
        speed = junctions.speeds(:, k);
        excess = ExcessEnergy(junctions.energies(:, k), speed, sets(k).legLength);
        for row = 1:rowCount
            rowInfo = plotRows(row, :);
            ax = panels(row, k);
            xLimits = xlim(ax) + [-1, 1]*style.junctionSpeedTolerance;
            yLimits = ylim(ax);
            panelEnergy = PanelEnergy(excess, speed, rowInfo.relativeToBG2, bg2Curves{row, k});
            inside = junctions.continuum == rowInfo.continuum & junctions.marks ~= "0" & ...
                speed >= xLimits(1) & speed <= xLimits(2) & ...
                panelEnergy >= yLimits(1) & panelEnergy <= yLimits(2);
            DrawJunctions(ax, [speed(inside), panelEnergy(inside)], junctions.marks(inside), style);
        end
    end
end

function style = PlotSettings(setCount)
    energyLabel = "(E - v^2/2) / leg length";
    differenceLabel = "difference from BG2";
    labels = ["First continuum", energyLabel; "Second continuum", energyLabel; ...
        "Second continuum, close-up", differenceLabel; ...
        "Second continuum, low speed", differenceLabel];
    % NaN energy limits are set from the visible branch data.
    style.rows = table([1; 2; 2; 2], [3, 7.5; 0, 17; 2, 5.5; 0.5, 3.5], ...
        [false; false; true; true], [NaN, NaN; NaN, NaN; -0.03, 0.02; -0.02, 0.035], ...
        labels, ["PK"; ""; ""; ""], [false; true; false; false], ...
        'VariableNames', {'continuum', 'speedLimits', 'relativeToBG2', 'energyLimits', ...
        'label', 'excludeFromLimits', 'showBGReference'});
    style.figureSize = [4*setCount, (29/9)*height(style.rows)]; % Keep the size per panel.
    style.energyMargin = 0.05;
    style.bg2SpeedMargin = 0.1;
    style.junctionSpeedTolerance = 1e-6; % Keep in-place junctions at the speed boundary.
    style.lineWidth = 1.5;
    style.referenceWidth = 0.75;
    style.grey = [0.77, 0.77, 0.77];
    style.dark = [0.19, 0.19, 0.19];
    style.gridAlpha = 0.12;
    style.fontSize = 10;
    style.markSize = 7;
    style.markWidth = 1;
    style.textSize = 9;
    style.labelGap = 2; % Pixels.
    style.patterns = ["PK", "B", "H", "F", "G"];
    style.familyLabels = ["PK", "BG/BE", "HG/HE", "FG/FE", "GG/GE"];
end

function branches = MeasureBranches(setInfo, plotContinua)
    continua = str2double(extractBetween(setInfo.branches, 2, 2));
    include = ismember(continua, plotContinua);
    paths = setInfo.branches(include);
    continua = continua(include);
    branches = repmat(struct('path', "", 'continuum', [], 'speed', [], 'excess', [], ...
        'broken', [], 'colour', [], 'lineType', '', 'pattern', ""), 1, numel(paths));
    for k = 1:numel(paths)
        [results, adm] = LoadTreeBranch(fullfile(setInfo.folder, paths(k)));
        [~, ~, colour, lineType, gait] = Gait_Identification(results);
        branches(k) = struct('path', paths(k), 'continuum', continua(k), ...
            'speed', adm.meanSpeed, 'excess', ExcessEnergy(adm.energy, adm.meanSpeed, setInfo.legLength), ...
            'broken', ~(adm.push & adm.forward & adm.retract), ...
            'colour', colour, 'lineType', lineType, 'pattern', string(gait.pattern));
    end
end

function curve = BG2Stretch(branches, setInfo, speedLimits, margin)
    assert(ismember(setInfo.bg2Branch, setInfo.branches), ...
        'CompareTrees:MissingBG2', 'No stored BG2 branch for %s.', setInfo.name);
    bg2 = branches([branches.path] == setInfo.bg2Branch);
    limits = speedLimits + [-1, 1]*margin;
    % Keep the contiguous stretch with samples bracketing both limits.
    left = bg2.speed(1:end-1);
    right = bg2.speed(2:end);
    intervals = find(max(left, right) >= limits(1) & min(left, right) <= limits(2));
    if ~isempty(setInfo.params.c2.BG2_pullingTop)
        first = find(left <= limits(1) & right > limits(1), 1, 'last');
        assert(~isempty(first), 'CompareTrees:BG2Coverage', ...
            'BG2 in %s needs a rising arc across mean speed %g.', setInfo.name, limits(1));
        intervals = intervals(intervals >= first);
    end
    assert(~isempty(intervals), 'CompareTrees:BG2Coverage', ...
        'BG2 in %s needs samples between mean speeds %g and %g.', setInfo.name, limits(1), limits(2));
    columns = intervals(1):intervals(end)+1;
    curve = struct('speed', bg2.speed(columns), 'excess', bg2.excess(columns));
    if curve.speed(end) < curve.speed(1)
        curve.speed = fliplr(curve.speed);
        curve.excess = fliplr(curve.excess);
    end
    assert(all(isfinite(curve.speed) & isfinite(curve.excess)), 'CompareTrees:InvalidBG2', ...
        'BG2 in %s has invalid samples in the stretch for mean speeds %g to %g.', ...
        setInfo.name, limits(1), limits(2));
    assert(all(diff(curve.speed) > 0), 'CompareTrees:NonmonotoneBG2', ...
        'BG2 in %s must have strictly monotone mean speed in the stretch for %g to %g.', ...
        setInfo.name, limits(1), limits(2));
    assert(curve.speed(1) <= limits(1) && curve.speed(end) >= limits(2), ...
        'CompareTrees:BG2Coverage', 'BG2 in %s must span mean speeds %g to %g.', ...
        setInfo.name, limits(1), limits(2));
end

function excess = ExcessEnergy(energy, speed, legLength)
    excess = (energy - speed.^2/2)/legLength;
end

function excess = PanelEnergy(excess, speed, relativeToBG2, bg2)
    if relativeToBG2
        excess = excess - interp1(bg2.speed, bg2.excess, speed, 'linear', NaN);
    end
end

function bounds = IncludeVisibleEnergy(bounds, speed, excess, speedLimits)
    values = excess(speed >= speedLimits(1) & speed <= speedLimits(2) & isfinite(excess));
    if ~isempty(values)
        bounds = [min(bounds(1), min(values)), max(bounds(2), max(values))];
    end
end

function DrawBranch(ax, branch, excess, style)
    plot(ax, branch.speed, excess, branch.lineType, 'Color', branch.colour, ...
        'LineWidth', style.lineWidth);
    if any(branch.broken)
        speed = branch.speed;
        speed(~branch.broken) = NaN;
        % A marker keeps a single column visible between admissible ones.
        plot(ax, speed, excess, branch.lineType, 'Color', style.grey, 'LineWidth', style.lineWidth, ...
            'Marker', 'o', 'MarkerSize', style.lineWidth, ...
            'MarkerEdgeColor', 'none', 'MarkerFaceColor', style.grey);
    end
end

function DrawLegend(ax, colours, style)
    % Use colour swatches because the line style can vary within a family.
    present = find(all(isfinite(colours), 2)).';
    entries = gobjects(size(present));
    for k = 1:numel(present)
        colour = colours(present(k), :);
        entries(k) = plot(ax, NaN, NaN, 's', 'MarkerSize', style.markSize, ...
            'MarkerEdgeColor', colour, 'MarkerFaceColor', colour);
    end
    if ~isempty(entries)
        key = legend(ax, entries, style.familyLabels(present), ...
            'Orientation', 'horizontal', 'Box', 'off', 'AutoUpdate', 'off', ...
            'FontSize', style.fontSize);
        key.Layout.Tile = 'south';
    end
end

function DrawJunctions(ax, points, marks, style)
    if isempty(marks)
        return;
    end
    plot(ax, points(:, 1), points(:, 2), 'o', 'MarkerSize', style.markSize, ...
        'MarkerEdgeColor', style.dark, 'MarkerFaceColor', 'w', ...
        'LineWidth', style.markWidth, 'Clipping', 'off');
    limits = [xlim(ax); ylim(ax)];
    centres = (points - limits(:, 1).') ./ diff(limits, 1, 2).';
    position = getpixelposition(ax);
    panelSize = position(3:4);
    gap = style.labelGap ./ panelSize;
    pixelsPerPoint = get(groot, 'ScreenPixelsPerInch')/72;
    markerRadius = ((style.markSize + style.markWidth)/2)*pixelsPerPoint ./ panelSize;
    occupied = [centres-markerRadius, centres+markerRadius];

    for k = 1:numel(marks)
        label = text(ax, 0, 0, marks(k), 'Units', 'normalized', 'Position', [0 0 0], ...
            'Color', style.dark, 'FontSize', style.textSize, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
        extent = label.Extent;
        labelBox = [extent(1:2)-gap, extent(1:2)+extent(3:4)+gap];
        anchor = FindLabelPosition(centres(k, :), labelBox, occupied, panelSize);
        label.Position = [anchor 0];
        occupied(end+1, :) = labelBox + [anchor anchor]; %#ok<AGROW>
    end
end

function anchor = FindLabelPosition(centre, labelBox, occupied, panelSize)
    % A nearest free position lies at the marker centre or along a box edge.
    low = labelBox(1:2);
    high = labelBox(3:4);
    x = [centre(1); occupied(:, 3)-low(1); occupied(:, 1)-high(1); -low(1); 1-high(1)];
    y = [centre(2); occupied(:, 4)-low(2); occupied(:, 2)-high(2); -low(2); 1-high(2)];
    [x, y] = ndgrid(x, y);
    candidates = [x(:), y(:)];
    lower = candidates + low;
    upper = candidates + high;
    fits = all(lower >= -eps & upper <= 1+eps, 2);
    overlaps = lower(:, 1) < occupied(:, 3).'-eps & upper(:, 1) > occupied(:, 1).'+eps & ...
        lower(:, 2) < occupied(:, 4).'-eps & upper(:, 2) > occupied(:, 2).'+eps;
    free = candidates(fits & ~any(overlaps, 2), :);
    assert(~isempty(free), 'CompareTrees:NoLabelSpace', ...
        'Could not place a junction label inside the axes.');
    [~, nearest] = min(vecnorm((free - centre) .* panelSize, 2, 2));
    anchor = free(nearest, :);
end
