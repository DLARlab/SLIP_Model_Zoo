function CheckStatePlotStyles()
%CHECKSTATEPLOTSTYLES Check branch gaps, line styles, and State Plot controls.
%   CheckStatePlotStyles uses invisible UI figures, prints one PASS line per
%   check, and stops at the first failure. Put SLIP_Quadruped and its four
%   code folders (including subfolders) on the MATLAB path before running.

    smooth = zeros(29, 40);
    smooth(1, :) = 0.01 * (1:40);
    smooth(2, :) = 0.9 + 0.005 * (1:40);
    smooth(5, :) = 0.001 * (1:40);
    jump = smooth;
    jump(6:13, 21:40) = jump(6:13, 21:40) + 10;

    breaks = BranchBreaks(smooth);
    assert(isequal(breaks, false(1, 39)), ...
        'BranchBreaks should return 39 false entries for the smooth branch.');
    [breaks, info] = BranchBreaks(jump);
    expected = false(1, 39);
    expected(20) = true;
    assert(isequal(breaks, expected) && isequal(info.columns, 20), ...
        'BranchBreaks should report only the jump between columns 20 and 21.');
    assert(isequal(BranchBreaks(jump(:, 19:22)), false(1, 3)), ...
        'BranchBreaks should return no breaks for a four-column branch with a jump.');
    fprintf('PASS BranchBreaks\n');

    fig = uifigure('Visible', 'off');
    plotCleanup = onCleanup(@() DeleteFigures(fig));
    ax = uiaxes(fig);
    plotView = SLIP_StatePlot_Quad(ax);
    name = 'SyntheticBranch.mat';
    h = plotView.plotBranch(jump);
    plotView.addBranch(struct('filename', name, 'results', jump, 'handle', h));
    assert(isequal(find(isnan(h.XData)), 21), ...
        'plotBranch should insert a single NaN after column 20.');
    axisIndex = [1 5 2];
    for column = [20 21]
        point = jump(axisIndex, column).';
        [branch, index, position] = plotView.nearest(point, h);
        assert(isequal(branch, 1) && isequal(index, column) && isequal(position, point), ...
            'nearest should return RESULTS column %d and its plotted coordinates.', column);
    end
    plotView.setAxisIndex([1 2 3]);
    plotView.refresh();
    assert(isequal(find(isnan(h.XData)), 21) && isequal(find(isnan(h.YData)), 21) && ...
        isequal(find(isnan(h.ZData)), 21), 'refresh should preserve the NaN gap on all three axes.');
    fprintf('PASS State Plot gaps and nearest result columns\n');

    defaultColor = h.Color;
    assert(strcmp(h.LineStyle, '-') && h.LineWidth == 2, ...
        'A new branch should be solid with width 2.');
    style = struct('LineStyle', '--', 'Color', [1 0 0], 'LineWidth', 3);
    plotView.setStyle(name, style);
    assert(strcmp(h.LineStyle, '--') && isequal(h.Color, [1 0 0]) && h.LineWidth == 3, ...
        'setStyle should apply the line style, colour, and width.');
    plotView.select(name);
    selectedStyle = plotView.getStyle(name);
    assert(h.LineWidth == 6 && selectedStyle.LineWidth == 3, ...
        'Selection should add 3 to the plotted width and keep the base width at 3.');
    plotView.select([]);
    assert(h.LineWidth == 3, 'Deselecting should restore the branch base width of 3.');
    rejected = false;
    try
        plotView.setStyle(name, struct('LineStyle', 'none'));
    catch err
        assert(strcmp(err.identifier, 'SLIP_StatePlot_Quad:Style'), ...
            'Invalid LineStyle should report SLIP_StatePlot_Quad:Style, got %s.', err.identifier);
        rejected = true;
    end
    assert(rejected, 'setStyle should reject an invalid LineStyle.');
    plotView.resetStyle(name);
    plotView.restoreStyle(name);
    assert(strcmp(h.LineStyle, '-') && h.LineWidth == 2 && isequal(h.Color, defaultColor), ...
        'resetStyle should restore the defaults and forget the previous style.');
    plotView.setStyle(name, style);
    plotView.removeBranch(1);
    h = plotView.plotBranch(jump);
    plotView.addBranch(struct('filename', name, 'results', jump, 'handle', h));
    plotView.restoreStyle(name);
    assert(strcmp(h.LineStyle, '--') && isequal(h.Color, [1 0 0]) && h.LineWidth == 3, ...
        'restoreStyle should reapply the saved style after replacing the line.');

    explicitName = 'ExplicitStyleBranch.mat';
    explicitColor = [0.2 0.3 0.4];
    explicitLine = plotView.plotBranch(jump, explicitColor, '-');
    plotView.addBranch(struct('filename', explicitName, 'results', jump, 'handle', explicitLine));
    plotView.setStyle(explicitName, style);
    plotView.refresh();
    plotView.resetStyle(explicitName);
    assert(isequal(explicitLine.Color, explicitColor) && strcmp(explicitLine.LineStyle, '-') && ...
        explicitLine.LineWidth == 2, 'resetStyle should restore the original explicit colour, solid line, and width 2.');
    plotView.removeBranch(plotView.find(explicitName));
    fprintf('PASS Branch styles, selection thickness, reset, and restore\n');

    controls = SLIP_StatePlotPanel_Quad(plotView);
    controls.buildView(uipanel(fig));
    ax.View = [0 0];
    controls.refreshView();
    controls.setRoadmapLimits();
    assert(isequal(ax.View, [0 90]) && strcmp(controls.UI.ViewMode.Value, 'Top'), ...
        'Roadmap should switch the axes and the View control from Side to Top.');
    assert(isequal(ax.XLim, controls.RoadmapLimits.X) && ...
        isequal(ax.YLim, controls.RoadmapLimits.Y) && isequal(ax.ZLim, controls.RoadmapLimits.Z), ...
        'Roadmap should still apply the roadmap limits.');
    fprintf('PASS Roadmap limits and top view\n');
    clear plotCleanup

    modelRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    asymmetrical = fullfile(modelRoot, 'P2_All_Common_Quadrupedal_Gaits', '2_Asymmetrical_Gaits');
    fixtures = {'C1', 'C1_BE2_10_20_2.mat'; 'C2', 'C2_FG3_10_20_2.mat'};
    for k = 1:size(fixtures, 1)
        fixturePath = fullfile(asymmetrical, fixtures{k, 1}, fixtures{k, 2});
        assert(isfile(fixturePath), 'Missing gait fixture %s.', fixturePath);
        data = load(fixturePath, 'results');
        assert(isfield(data, 'results'), 'Missing results in gait fixture %s.', fixturePath);
        [~, ~, ~, lineStyle] = Gait_Identification(data.results);
        assert(strcmp(lineStyle, '-'), 'Gait_Identification should return a solid line for %s.', fixturePath);
    end
    fprintf('PASS Solid defaults for extended and multi-apex gait fixtures\n');

    folder = fullfile(asymmetrical, 'C1');
    name = 'C1_BG2_10_20_2.mat';
    assert(isfile(fullfile(folder, name)), 'Missing GUI fixture %s.', fullfile(folder, name));
    [fig, api] = SLIP_Quadruped_GUI('Visible', 'off');
    guiCleanup = onCleanup(@() DeleteFigures(fig));
    api.LoadDataset(folder, name);
    api.SetBranchStyle(name, struct('LineStyle', ':', 'LineWidth', 4));
    style = api.GetBranchStyle(name);
    assert(strcmp(style.LineStyle, ':') && style.LineWidth == 4, ...
        'The GUI style API should report the dotted line and base width 4.');
    api.DeleteSelectedDataset();
    state = api.GetState();
    assert(isempty(state.plotted), 'Deleting the selected branch should remove it from the State Plot.');
    api.LoadDataset(folder, name);
    style = api.GetBranchStyle(name);
    assert(strcmp(style.LineStyle, ':') && style.LineWidth == 4, ...
        'Loading a previously styled branch again should restore its style.');

    infoTab = findall(fig, 'Type', 'uitab', 'Title', 'Info');
    assert(isscalar(infoTab), 'Expected one Info tab in the GUI.');
    list = findall(infoTab, 'Type', 'uilistbox');
    assert(isscalar(list), 'Expected one branch list in the Info tab.');
    menu = list.ContextMenu;
    assert(isscalar(menu) && isgraphics(menu) && numel(menu.Children) == 2, ...
        'The branch list should have a context menu with two items.');
    propertiesItem = findall(menu, 'Type', 'uimenu', 'Text', 'Line Properties...');
    resetItem = findall(menu, 'Type', 'uimenu', 'Text', 'Reset Line Style');
    assert(isscalar(propertiesItem) && isscalar(resetItem), ...
        'Expected Line Properties and Reset Line Style menu items.');
    feval(menu.ContextMenuOpeningFcn, menu, struct('InteractionInformation', struct('Item', [])));
    assert(strcmp(propertiesItem.Enable, 'off') && strcmp(resetItem.Enable, 'off'), ...
        'A right-click on blank space should disable both actions even with a current branch.');
    feval(menu.ContextMenuOpeningFcn, menu, struct());
    assert(strcmp(propertiesItem.Enable, 'on') && strcmp(resetItem.Enable, 'on'), ...
        'When the event has no item information the actions should use the current selection.');
    feval(menu.ContextMenuOpeningFcn, menu, struct('InteractionInformation', ...
        struct('Item', find(strcmp(list.Items, '<None>'), 1))));
    assert(strcmp(propertiesItem.Enable, 'off') && strcmp(resetItem.Enable, 'off'), ...
        'Both line style actions should be disabled for <None>.');
    list.Value = '<None>';
    feval(menu.ContextMenuOpeningFcn, menu, struct('InteractionInformation', ...
        struct('Item', find(strcmp(list.Items, name), 1))));
    assert(strcmp(propertiesItem.Enable, 'on') && strcmp(resetItem.Enable, 'on'), ...
        'The right-clicked branch should enable both actions even when it is unselected.');

    dialogTitle = ['Line Properties: ' name];
    previous = findall(groot, 'Type', 'figure', 'Name', dialogTitle);
    feval(propertiesItem.MenuSelectedFcn, propertiesItem, []);
    dialogs = findall(groot, 'Type', 'figure', 'Name', dialogTitle);
    dialogs = dialogs(arrayfun(@(dialog) ~any(dialog == previous), dialogs));
    dialogCleanup = onCleanup(@() DeleteFigures(dialogs));
    assert(isscalar(dialogs) && strcmp(dialogs.Visible, 'off'), ...
        'Line Properties should open one invisible dialog for the right-clicked branch.');
    cancelButton = findall(dialogs, 'Type', 'uibutton', 'Text', 'Cancel');
    assert(isscalar(cancelButton), 'The Line Properties dialog should have a Cancel button.');
    feval(cancelButton.ButtonPushedFcn, cancelButton, []);
    assert(~isgraphics(dialogs), 'Cancel should close the Line Properties dialog.');
    clear dialogCleanup
    delete(fig);
    clear guiCleanup
    fprintf('PASS GUI style API and branch context menu dialog\n');
end

function DeleteFigures(figures)
    valid = isgraphics(figures);
    if any(valid)
        delete(figures(valid));
    end
end
