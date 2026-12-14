classdef SLIP_LineStyleDialog_Quad < handle
%SLIP_LINESTYLEDIALOG_QUAD Edit the line properties of a plotted branch.
%   D = SLIP_LineStyleDialog_Quad(PARENTFIGURE, NAME, STYLE, APPLYFCN) opens
%   a dialog for the branch NAME using STYLE.Color, STYLE.LineStyle and
%   STYLE.LineWidth. Apply and OK pass the edited style to APPLYFCN. Reset
%   passes 'reset'. D.UI holds the controls, D.Figure is the dialog window,
%   and D.currentStyle() reads the values shown in the dialog.

    properties
        Figure
        UI = struct()
    end

    methods
        function obj = SLIP_LineStyleDialog_Quad(parentFigure, name, style, applyFcn)
            windowStyle = 'normal';
            if strcmp(parentFigure.Visible, 'on')
                windowStyle = 'modal';
            end
            dialogSize = [320 160];
            parentPosition = parentFigure.Position;
            origin = parentPosition(1:2) + (parentPosition(3:4) - dialogSize) / 2;
            obj.Figure = uifigure('Name', sprintf('Line Properties: %s', name), ...
                'WindowStyle', windowStyle, 'Position', [origin dialogSize], ...
                'Resize', 'off', 'Visible', 'off');

            grid = uigridlayout(obj.Figure, [4 2]);
            grid.RowHeight = {24, 24, 24, 32};
            grid.ColumnWidth = {'fit', '1x'};
            grid.Padding = SLIP_GUIStyle_Quad.Padding.Window;
            grid.RowSpacing = SLIP_GUIStyle_Quad.Gap.L;
            grid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.L;

            label = uilabel(grid, 'Text', 'Line style');
            label.Layout.Row = 1;
            label.Layout.Column = 1;
            obj.UI.LineStyle = uidropdown(grid, ...
                'Items', {'Solid', 'Dashed', 'Dotted', 'Dash-dot'}, ...
                'ItemsData', {'-', '--', ':', '-.'}, 'Value', style.LineStyle);
            obj.UI.LineStyle.Layout.Row = 1;
            obj.UI.LineStyle.Layout.Column = 2;

            label = uilabel(grid, 'Text', 'Colour');
            label.Layout.Row = 2;
            label.Layout.Column = 1;
            obj.buildColorControl(grid, style.Color);

            label = uilabel(grid, 'Text', 'Line width');
            label.Layout.Row = 3;
            label.Layout.Column = 1;
            obj.UI.LineWidth = uieditfield(grid, 'numeric', 'Limits', [0.5 10], ...
                'Value', style.LineWidth);
            obj.UI.LineWidth.Layout.Row = 3;
            obj.UI.LineWidth.Layout.Column = 2;

            buttons = uigridlayout(grid, [1 4]);
            buttons.Layout.Row = 4;
            buttons.Layout.Column = [1 2];
            buttons.ColumnWidth = {'1x', '1x', '1x', '1x'};
            buttons.Padding = SLIP_GUIStyle_Quad.Padding.DialogButtons;
            buttons.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.M;
            obj.UI.ApplyButton = uibutton(buttons, 'Text', 'Apply', ...
                'ButtonPushedFcn', @(~, ~) obj.apply(applyFcn, obj.currentStyle(), false));
            obj.UI.OKButton = uibutton(buttons, 'Text', 'OK', ...
                'ButtonPushedFcn', @(~, ~) obj.apply(applyFcn, obj.currentStyle(), true));
            obj.UI.CancelButton = uibutton(buttons, 'Text', 'Cancel', ...
                'ButtonPushedFcn', @(~, ~) delete(obj.Figure));
            obj.UI.ResetButton = uibutton(buttons, 'Text', 'Reset', ...
                'ButtonPushedFcn', @(~, ~) obj.apply(applyFcn, 'reset', true));
            obj.Figure.Visible = parentFigure.Visible;
        end

        function style = currentStyle(obj)
            if isfield(obj.UI, 'ColorPicker')
                color = obj.UI.ColorPicker.Value;
            else
                color = obj.UI.ColorSwatch.BackgroundColor;
            end
            style = struct('Color', color, 'LineStyle', char(obj.UI.LineStyle.Value), ...
                'LineWidth', obj.UI.LineWidth.Value);
        end
    end

    methods (Static)
        function attachMenu(parentFigure, list, openFcn, resetFcn)
            % Share the list's branch menu between both State Plot windows.
            menu = uicontextmenu(parentFigure, 'UserData', '', ...
                'ContextMenuOpeningFcn', @(src, event) PrepareMenu(src, event, list));
            uimenu(menu, 'Text', 'Line Properties...', 'Enable', 'off', ...
                'MenuSelectedFcn', @(~, ~) RunMenuAction(menu, list, openFcn));
            uimenu(menu, 'Text', 'Reset Line Style', 'Enable', 'off', ...
                'MenuSelectedFcn', @(~, ~) RunMenuAction(menu, list, resetFcn));
            list.ContextMenu = menu;
        end
    end

    methods (Access = private)
        function buildColorControl(obj, grid, color)
            colorGrid = uigridlayout(grid, [1 2]);
            colorGrid.Layout.Row = 2;
            colorGrid.Layout.Column = 2;
            colorGrid.Padding = SLIP_GUIStyle_Quad.Padding.None;
            colorGrid.ColumnSpacing = SLIP_GUIStyle_Quad.Gap.M;
            if exist('uicolorpicker', 'file') || exist('uicolorpicker', 'builtin')
                colorGrid.ColumnWidth = {40, '1x'};
                obj.UI.ColorPicker = uicolorpicker(colorGrid, 'Value', color);
            else
                colorGrid.ColumnWidth = {80, 24};
                obj.UI.ColorButton = uibutton(colorGrid, 'Text', 'Choose...', ...
                    'ButtonPushedFcn', @(~, ~) obj.chooseColor());
                obj.UI.ColorSwatch = uilabel(colorGrid, 'Text', '', 'BackgroundColor', color);
            end
        end

        function chooseColor(obj)
            color = uisetcolor(obj.UI.ColorSwatch.BackgroundColor);
            if numel(color) == 3 && isgraphics(obj.UI.ColorSwatch)
                obj.UI.ColorSwatch.BackgroundColor = color;
            end
        end

        function apply(obj, applyFcn, style, closeAfter)
            applyFcn(style);
            if closeAfter && isgraphics(obj.Figure)
                delete(obj.Figure);
            end
        end
    end
end

function PrepareMenu(menu, event, list)
    name = list.Value;
    if HasMember(event, 'InteractionInformation')
        interaction = event.InteractionInformation;
        if HasMember(interaction, 'Item')
            % An empty Item means the user clicked a blank part of the list.
            name = '';
            index = interaction.Item;
            if isscalar(index) && isnumeric(index) && index == fix(index) && ...
                    index >= 1 && index <= numel(list.Items)
                names = cellstr(string(list.Items));
                name = names{index};
            end
        end
    end
    menu.UserData = name;
    enabled = ~isempty(name) && ~strcmp(name, '<None>');
    set(menu.Children, 'Enable', SLIP_GUIStyle_Quad.OnOff(enabled));
end

function RunMenuAction(menu, list, action)
    name = menu.UserData;
    if ~isempty(name) && ~strcmp(name, '<None>') && any(strcmp(list.Items, name))
        action(name);
    end
end

function tf = HasMember(value, name)
    tf = (isstruct(value) && isfield(value, name)) || (isobject(value) && isprop(value, name));
end
