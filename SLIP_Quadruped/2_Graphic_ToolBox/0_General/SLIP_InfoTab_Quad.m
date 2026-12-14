classdef SLIP_InfoTab_Quad < handle
%SLIP_INFOTAB_QUAD The Info tab of SLIP_Quadruped_GUI: plotted branches, solution info, axes, Save Plot.
%   TAB = SLIP_InfoTab_Quad(HOST) holds the tab's state; TAB.build(PARENT,
%   FIG, AX, STATEPLOT, STATEPLOTCONTROLS) builds in PARENT (a uitab):
%       Plotted Datasets   the branches on the State Plot (a click selects or
%                          deselects one), with Delete and a right-click menu
%                          to edit or reset line properties
%       Solution Info      Cursor Info (hover) and Selected Info (current
%                          solution); Remove Selected
%       Axis, View         the State Plot's limits, ratio and view angles
%                          (STATEPLOTCONTROLS.buildLimits / buildView)
%       Save Plot          the State Plot with its axis and Data Info
%                          selections, as .png or .pdf in the data folder's _Media
%
%   HOST fields (values, and function handles into the manager that read live state):
%       Session                       SLIP_Session_Quad (solutions, data folder, colorbar)
%       AxisOptions, ParameterOptions display names of the states and parameters
%       ParameterIndex(name)
%       ActivateDataset(name), ClearDatasetSelection()
%       DeleteSelected(), ClearCurrentSolution()   the Delete and Remove Selected buttons
%       DataInfoValues()              fixed / varying parameter and value of Data Info
%       SetStatus(message)
%
%   Called by the manager: refreshList(), refreshSolutionInfo(), layout(),
%   windowClicked() (the window's button-down, for list boxes without
%   ClickedFcn), savePlot(); the manager reads and sets UI.DatasetList
%   (ApiState also returns UI.DeleteButton and UI.RemoveSelectedButton).
%   D = openLineProperties(NAME) opens the style dialog.
%   applyLineStyle(NAME, STYLE) changes the line or restores its defaults
%   when STYLE is 'reset'.

    properties
        Host
        Session
        Figure = []
        Axes = []
        StatePlot = []                  % SLIP_StatePlot_Quad
        StatePlotControls = []          % SLIP_StatePlotPanel_Quad
        AxisOptions = {}
        ParameterOptions = {}
        ListChangedThisClick = false    % the list's value changed during this click
        MinHeight = struct('Hover', 260, 'Selected', 300)
        UI = struct()
    end

    methods
        function obj = SLIP_InfoTab_Quad(host, parent, fig, ax, statePlot, statePlotControls)
            obj.Host = host;
            obj.Session = host.Session;
            obj.AxisOptions = host.AxisOptions;
            obj.ParameterOptions = host.ParameterOptions;
            none = gobjects(0);
            obj.UI = struct('HoverScroll', none, 'HoverContent', none, ...
                'SelectedScroll', none, 'SelectedContent', none);
            if nargin > 1
                obj.build(parent, fig, ax, statePlot, statePlotControls);
            end
        end

        function build(obj, parent, fig, ax, statePlot, statePlotControls)
            % the tab in PARENT; FIG for dialogs; AX, STATEPLOT (SLIP_StatePlot_Quad) and
            % STATEPLOTCONTROLS (SLIP_StatePlotPanel_Quad: Axis and View panels) of the State Plot
            obj.Figure = fig;
            obj.Axes = ax;
            obj.StatePlot = statePlot;
            obj.StatePlotControls = statePlotControls;
            infoGrid = uigridlayout(parent, [5, 1]);
            infoGrid.RowHeight = {'1x', 150, 176, 'fit', 'fit'};
            infoGrid.ColumnWidth = {'1x'};
            infoGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            infoGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.XL;

            currentDatasetsPanel = uipanel(infoGrid, 'Title', 'Plotted Datasets');
            currentDatasetsPanel.Layout.Row = 1;
            currentDatasetsPanel.Layout.Column = 1;
            currentDatasetGrid = uigridlayout(currentDatasetsPanel, [2, 1]);
            currentDatasetGrid.RowHeight = {'1x', 'fit'};
            currentDatasetGrid.ColumnWidth = {'1x'};
            currentDatasetGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            currentDatasetGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            obj.UI.DatasetList = uilistbox(currentDatasetGrid, ...
                'Items', {'<None>'}, ...
                'Value', '<None>', ...
                'ValueChangedFcn', @(src, event) obj.listChanged(src, event));
            obj.UI.DatasetList.Layout.Row = 1;
            obj.UI.DatasetList.Layout.Column = 1;
            if isprop(obj.UI.DatasetList, 'ClickedFcn')
                obj.UI.DatasetList.ClickedFcn = @(src, event) obj.listClicked(src, event);
            end
            SLIP_LineStyleDialog_Quad.attachMenu(obj.Figure, obj.UI.DatasetList, ...
                @(name) obj.openLineProperties(name), @(name) obj.applyLineStyle(name, 'reset'));

            obj.UI.DeleteButton = uibutton(currentDatasetGrid, 'Text', 'Delete', ...
                'ButtonPushedFcn', @(src, event) obj.Host.DeleteSelected());
            obj.UI.DeleteButton.Layout.Row = 2;
            obj.UI.DeleteButton.Layout.Column = 1;

            cursorInfoPanel = uipanel(infoGrid, 'Title', 'Solution Info');
            cursorInfoPanel.Layout.Row = 2;
            cursorInfoPanel.Layout.Column = 1;
            cursorInfoGrid = uigridlayout(cursorInfoPanel, [2, 2]);
            cursorInfoGrid.RowHeight = {'1x', 'fit'};
            cursorInfoGrid.ColumnWidth = {'1x', '1x'};
            cursorInfoGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            cursorInfoGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
            cursorInfoGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.HoverScroll = uipanel(cursorInfoGrid, ...
                'Title', 'Cursor Info', ...
                'Scrollable', 'on');
            obj.UI.HoverScroll.Layout.Row = 1;
            obj.UI.HoverScroll.Layout.Column = 1;
            obj.UI.HoverContent = uipanel(obj.UI.HoverScroll, ...
                'BorderType', 'none', ...
                'Position', [1, 1, 200, obj.MinHeight.Hover]);
            cursorHoverGrid = uigridlayout(obj.UI.HoverContent, [1, 1]);
            cursorHoverGrid.RowHeight = {'1x'};
            cursorHoverGrid.ColumnWidth = {'1x'};
            cursorHoverGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            cursorHoverGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;

            obj.UI.HoverLabel = uilabel(cursorHoverGrid, 'Text', 'Move over a branch point', ...
                'WordWrap', 'on', 'VerticalAlignment', 'top');
            obj.UI.HoverLabel.Layout.Row = 1;
            obj.UI.HoverLabel.Layout.Column = 1;

            obj.UI.SelectedScroll = uipanel(cursorInfoGrid, ...
                'Title', 'Selected Info', ...
                'Scrollable', 'on');
            obj.UI.SelectedScroll.Layout.Row = 1;
            obj.UI.SelectedScroll.Layout.Column = 2;
            obj.UI.SelectedContent = uipanel(obj.UI.SelectedScroll, ...
                'BorderType', 'none', ...
                'Position', [1, 1, 200, obj.MinHeight.Selected]);
            cursorSelectedGrid = uigridlayout(obj.UI.SelectedContent, [1, 1]);
            cursorSelectedGrid.RowHeight = {'1x'};
            cursorSelectedGrid.ColumnWidth = {'1x'};
            cursorSelectedGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            cursorSelectedGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;

            obj.UI.SelectedLabel = uilabel(cursorSelectedGrid, 'Text', 'Click a branch point to lock selected data info', ...
                'WordWrap', 'on', 'VerticalAlignment', 'top');
            obj.UI.SelectedLabel.Layout.Row = 1;
            obj.UI.SelectedLabel.Layout.Column = 1;

            obj.UI.RemoveSelectedButton = uibutton(cursorInfoGrid, 'Text', 'Remove Selected', ...
                'ButtonPushedFcn', @(src, event) obj.Host.ClearCurrentSolution());
            obj.UI.RemoveSelectedButton.Layout.Row = 2;
            obj.UI.RemoveSelectedButton.Layout.Column = [1 2];

            plotSettingsPanel = uipanel(infoGrid, 'Title', 'Axis');
            plotSettingsPanel.Layout.Row = 3;
            plotSettingsPanel.Layout.Column = 1;
            obj.StatePlotControls.buildLimits(plotSettingsPanel);

            viewPanel = uipanel(infoGrid, 'Title', 'View');
            viewPanel.Layout.Row = 4;
            viewPanel.Layout.Column = 1;
            obj.StatePlotControls.buildView(viewPanel);

            savePanel = uipanel(infoGrid, 'Title', 'Save Plot');
            savePanel.Layout.Row = 5;
            savePanel.Layout.Column = 1;
            saveGrid = uigridlayout(savePanel, [2, 2]);
            saveGrid.RowHeight = {'fit', 'fit'};
            saveGrid.ColumnWidth = {'fit', '1x'};
            saveGrid.Padding = SLIP_GUIStyle_Quad.Padding.Panel;
            saveGrid.RowSpacing = SLIP_GUIStyle_Quad.Gap.M;
            saveGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            saveLabel = uilabel(saveGrid, 'Text', 'File Name:');
            saveLabel.Layout.Row = 1;
            saveLabel.Layout.Column = 1;

            obj.UI.FileNameInput = uieditfield(saveGrid, 'text');
            obj.UI.FileNameInput.Layout.Row = 1;
            obj.UI.FileNameInput.Layout.Column = 2;

            obj.UI.FormatDropdown = uidropdown(saveGrid, 'Items', {'.png', '.pdf'}, 'Value', '.png');
            obj.UI.FormatDropdown.Layout.Row = 2;
            obj.UI.FormatDropdown.Layout.Column = 1;

            saveButton = uibutton(saveGrid, 'Text', 'Save Plot', ...
                'ButtonPushedFcn', @(src, event) obj.savePlot());
            saveButton.Layout.Row = 2;
            saveButton.Layout.Column = 2;
        end

        function refreshSolutionInfo(obj)
            obj.UI.HoverLabel.Text = SLIP_InfoTab_Quad.FormatInfoText(obj.Session.HoverSolution, 'Move over a branch point');
            obj.UI.SelectedLabel.Text = SLIP_InfoTab_Quad.FormatInfoText(obj.Session.CurrentSolution, ...
                'Click a branch point to lock selected data info');
        end

        function refreshList(obj)
            datasetNames = cellfun(@(dataStruct) dataStruct.filename, obj.StatePlot.Branches, 'UniformOutput', false);
            obj.UI.DatasetList.Items = [{'<None>'}, datasetNames];
            if ~isempty(obj.StatePlot.Selected) && any(strcmp(obj.UI.DatasetList.Items, obj.StatePlot.Selected))
                obj.UI.DatasetList.Value = obj.StatePlot.Selected;
            else
                obj.UI.DatasetList.Value = '<None>';
            end
        end

        function layout(obj)
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.HoverScroll, obj.UI.HoverContent, obj.MinHeight.Hover);
            SLIP_GUIStyle_Quad.FitScrollContent(obj.UI.SelectedScroll, obj.UI.SelectedContent, obj.MinHeight.Selected);
        end

        function d = openLineProperties(obj, name)
            d = SLIP_LineStyleDialog_Quad(obj.Figure, name, obj.StatePlot.getStyle(name), ...
                @(style) obj.applyLineStyle(name, style));
        end

        function applyLineStyle(obj, name, style)
            if (ischar(style) || (isstring(style) && isscalar(style))) && strcmp(style, 'reset')
                obj.StatePlot.resetStyle(name);
                obj.Host.SetStatus(sprintf('Reset line style for %s.', name));
            else
                obj.StatePlot.setStyle(name, style);
                obj.Host.SetStatus(sprintf('Updated line style for %s.', name));
            end
        end

        function windowClicked(obj)
            if ~isgraphics(obj.Figure) || ~isgraphics(obj.UI.DatasetList)
                return;
            end
            obj.ListChangedThisClick = false;
            if isprop(obj.UI.DatasetList, 'ClickedFcn')
                return;
            end

            currentObject = [];
            if isprop(obj.Figure, 'CurrentObject')
                currentObject = obj.Figure.CurrentObject;
            end
            if ~isequal(currentObject, obj.UI.DatasetList)
                return;
            end

            drawnow limitrate;
            if ~obj.ListChangedThisClick && strcmp(obj.UI.DatasetList.Value, '<None>') && ~isempty(obj.StatePlot.Selected)
                obj.Host.ClearDatasetSelection();
            end
        end

        function savePlot(obj)
            fname = obj.UI.FileNameInput.Value;
            ext = obj.UI.FormatDropdown.Value;
            if isempty(fname)
                uialert(obj.Figure, 'Please enter a file name.', 'Missing File Name');
                return;
            end

            fullPath = fullfile(ResultFolder(obj.Session.DataFolder, 'Media'), [fname, ext]);
            exportFigure = obj.exportFigure();
            cleanupExportFigure = onCleanup(@() SLIP_InfoTab_Quad.DeleteValid(exportFigure));
            if strcmp(ext, '.pdf')
                exportgraphics(exportFigure, fullPath, 'ContentType', 'vector');
            else
                exportgraphics(exportFigure, fullPath);
            end
            msg = msgbox(['Plot saved to: ', fullPath], 'Save Successful', 'help');
            pause(1.5);
            if isvalid(msg)
                delete(msg);
            end
            obj.Host.SetStatus(['Saved branch plot to ' fullPath]);
        end
    end

    methods (Access = private)
        function listChanged(obj, ~, ~)
            obj.ListChangedThisClick = true;
            selectedDataset = obj.UI.DatasetList.Value;
            if strcmp(selectedDataset, '<None>') || isempty(selectedDataset)
                obj.Host.ClearDatasetSelection();
                return;
            end

            obj.Host.ActivateDataset(selectedDataset);
        end

        function listClicked(obj, src, event)
            if obj.ListChangedThisClick
                obj.ListChangedThisClick = false;
                return;
            end

            clickedIndex = [];
            if isprop(event, 'InteractionInformation') && isprop(event.InteractionInformation, 'Item')
                clickedIndex = event.InteractionInformation.Item;
            end
            if isempty(clickedIndex) || clickedIndex < 1 || clickedIndex > numel(src.Items)
                return;
            end

            clickedNames = cellstr(string(src.Items));
            clickedName = clickedNames{clickedIndex};
            if strcmp(clickedName, '<None>')
                obj.Host.ClearDatasetSelection();
                return;
            end

            if strcmp(clickedName, obj.StatePlot.Selected)
                obj.Host.ClearDatasetSelection();
            else
                obj.Host.ActivateDataset(clickedName);
            end
        end

        function exportFig = exportFigure(obj)
            exportFig = figure('Visible', 'off', 'Color', 'w', 'Position', [100, 100, 1200, 900]);
            exportAx = axes(exportFig, 'Position', [0.10, 0.12, 0.72, 0.58]);
            hold(exportAx, 'on');
            grid(exportAx, 'on');
            view(exportAx, obj.Axes.View);
            exportAx.Box = 'on';
            exportAx.FontSize = 13;

            copiedChildren = copyobj(allchild(obj.Axes), exportAx);
            set(copiedChildren, 'HitTest', 'off');

            xlim(exportAx, obj.Axes.XLim);
            ylim(exportAx, obj.Axes.YLim);
            zlim(exportAx, obj.Axes.ZLim);
            title(exportAx, obj.Axes.Title.String, 'Interpreter', 'none', 'FontSize', 16);
            xlabel(exportAx, obj.AxisOptions{obj.StatePlot.AxisIndex(1)}, 'Interpreter', 'latex', 'FontSize', 15);
            ylabel(exportAx, obj.AxisOptions{obj.StatePlot.AxisIndex(2)}, 'Interpreter', 'latex', 'FontSize', 15);
            zlabel(exportAx, obj.AxisOptions{obj.StatePlot.AxisIndex(3)}, 'Interpreter', 'latex', 'FontSize', 15);

            if ~isempty(obj.Session.Colorbar) && isgraphics(obj.Session.Colorbar)
                exportCb = colorbar(exportAx);
                exportCb.Label.String = obj.Session.Colorbar.Label.String;
                exportCb.Label.Interpreter = 'latex';
                exportCb.Label.FontSize = obj.Session.Colorbar.Label.FontSize;
                colormap(exportAx, colormap(obj.Axes));
                caxis(exportAx, caxis(obj.Axes));
            end

            obj.addExportControls(exportFig);
        end

        function addExportControls(obj, exportFigure)
            values = obj.Host.DataInfoValues();
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.10, 0.83, 0.18, 0.08], 'X-axis dropdown', obj.AxisOptions{obj.StatePlot.AxisIndex(1)});
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.31, 0.83, 0.18, 0.08], 'Y-axis dropdown', obj.AxisOptions{obj.StatePlot.AxisIndex(2)});
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.52, 0.83, 0.18, 0.08], 'Z-axis dropdown', obj.AxisOptions{obj.StatePlot.AxisIndex(3)});

            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.10, 0.71, 0.18, 0.08], 'Fixed parameter', obj.parameterLatex(values.FixedParameter));
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.31, 0.71, 0.18, 0.08], 'Fixed value', SLIP_InfoTab_Quad.ValueLatex(values.FixedValue));
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.52, 0.71, 0.18, 0.08], 'Varying parameter', obj.parameterLatex(values.VaryingParameter));
            SLIP_InfoTab_Quad.AddLabeledBox(exportFigure, [0.73, 0.71, 0.18, 0.08], 'Varying value', SLIP_InfoTab_Quad.ValueLatex(values.VaryingValue));

            annotation(exportFigure, 'textbox', [0.10, 0.93, 0.50, 0.04], ...
                'String', 'Exported Branch Plot Controls', ...
                'Interpreter', 'none', ...
                'EdgeColor', 'none', ...
                'FontWeight', 'bold', ...
                'FontSize', 14);
        end

        function latexText = parameterLatex(obj, selectedParam)
            if isempty(selectedParam) || strcmp(selectedParam, '<none>')
                latexText = '\mathrm{none}';
                return;
            end

            paramIdx = obj.Host.ParameterIndex(selectedParam);
            if isempty(paramIdx)
                latexText = SLIP_InfoTab_Quad.EscapeLatex(selectedParam);
                return;
            end

            latexText = SLIP_InfoTab_Quad.StripLatex(obj.ParameterOptions{paramIdx});
        end
    end

    methods (Static)
        function textOut = FormatInfoText(selection, emptyText)
            if nargin < 2 || isempty(emptyText)
                emptyText = 'No data available';
            end

            if isempty(selection.results)
                textOut = emptyText;
                return;
            end

            pos = selection.position;
            textOut = sprintf('Dataset: %s\nIndex: %d\nX: %.4f\nY: %.4f\nZ: %.4f', ...
                selection.datasetName, selection.index, pos(1), pos(2), pos(3));
        end
    end

    methods (Static, Access = private)
        function AddLabeledBox(exportFigure, boxPosition, labelText, latexValue)
            annotation(exportFigure, 'textbox', [boxPosition(1), boxPosition(2) + 0.045, boxPosition(3), 0.03], ...
                'String', labelText, ...
                'Interpreter', 'none', ...
                'EdgeColor', 'none', ...
                'FontSize', 11, ...
                'HorizontalAlignment', 'left');

            annotation(exportFigure, 'textbox', boxPosition, ...
                'String', ['$' SLIP_InfoTab_Quad.StripLatex(latexValue) '$'], ...
                'Interpreter', 'latex', ...
                'BackgroundColor', [1, 1, 1], ...
                'EdgeColor', [0.35, 0.35, 0.35], ...
                'LineWidth', 0.8, ...
                'FontSize', 13, ...
                'HorizontalAlignment', 'left', ...
                'VerticalAlignment', 'middle');
        end

        function latexText = ValueLatex(selectedValue)
            if isempty(selectedValue) || strcmp(selectedValue, '<none>')
                latexText = '\mathrm{none}';
            else
                latexText = SLIP_InfoTab_Quad.EscapeLatex(selectedValue);
            end
        end

        function textOut = StripLatex(textIn)
            textOut = strrep(char(string(textIn)), '$', '');
        end

        function textOut = EscapeLatex(textIn)
            textOut = strrep(char(string(textIn)), '\', '\textbackslash{}');
            textOut = strrep(textOut, '_', '\_');
        end

        function DeleteValid(graphicsObj)
            if ~isempty(graphicsObj) && isvalid(graphicsObj)
                delete(graphicsObj);
            end
        end
    end
end
