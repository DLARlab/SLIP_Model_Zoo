classdef SLIP_GUIStyle_Quad
%SLIP_GUISTYLE_QUAD Sizes, gaps, colours and small helpers shared by the panels of SLIP_Quadruped_GUI.
%   The values are those the GUI has always used; the panels, tabs and
%   launchers of 2_Graphic_ToolBox take them from here, so a change here
%   applies to all of them. Nothing is instantiated: use the class name.
%
%   SLIP_GUIStyle_Quad.Padding.<role>   uigridlayout Padding, [left bottom right top]
%       None           [0 0 0 0]       grids that only place other grids
%       Axes           [4 4 4 4]       a grid around one set of axes
%       Controls       [6 4 6 4]       control bands (Play and Control, Playback/Record, Floquet)
%       Tool           [6 5 6 5]       the Noise, Prediction and Solve sections of the Solve tab
%       Panel          [6 6 6 6]       the content of a titled panel
%       Tab            [10 10 10 10]   the content of a tab
%       Window         [12 12 12 12]   the main window
%       DialogButtons  [0 8 0 0]       the button row of a settings dialog
%   SLIP_GUIStyle_Quad.Gap.<size>       RowSpacing / ColumnSpacing
%       None 0, XXS 3, XS 4, S 5, M 6, L 8, XL 10, XXL 12
%   SLIP_GUIStyle_Quad.Size.<name>      fixed heights
%       StatusRow 42 (status line of a Continuation Preview), PreviewRow 230
%       (Continuation Preview of the 1D, Para and 2D subtabs)
%   SLIP_GUIStyle_Quad.Color.<name>     marks the tabs add to the State Plot and the preview
%       Marker          [0 0 0]          current solution, continuation seed pair
%       Candidate       [0.55 0.55 0.55] predicted / solved seed of the Solve tab
%       Solved          [0 0 0]          solved seed in the preview
%       Predicted       [0.65 0.65 0.65] predicted seed in the preview
%       DefaultOrbit    [0 0.4470 0.7410] preview of a seed whose gait is not identified
%       LabelBackground [1 1 1]          background of the marker labels
%
%   Helpers:
%       ROW = SLIP_GUIStyle_Quad.CenteredRow(PARENT, ROWINDEX, HEIGHTS, SHAPE)
%           a grid of SHAPE centred in a band {margin, row, margin} (HEIGHTS)
%           in row ROWINDEX of PARENT
%       SLIP_GUIStyle_Quad.FitScrollContent(SCROLLPANEL, CONTENTPANEL, MINHEIGHT)
%           the content of a scrollable panel fills its width, at least MINHEIGHT high
%       SLIP_GUIStyle_Quad.OnOff(TF), SLIP_GUIStyle_Quad.YesNo(TF)   'on'/'off', 'Yes'/'No'
%       SLIP_GUIStyle_Quad.HasGraphics(H)       H holds a valid graphics object
%       SLIP_GUIStyle_Quad.SetText(H, TEXT)     Value or Text of a field or label
%       SLIP_GUIStyle_Quad.SafeFilename(TEXT, FALLBACK)   TEXT as a file name component

    properties (Constant)
        Padding = struct('None', [0 0 0 0], 'Axes', [4 4 4 4], 'Controls', [6 4 6 4], ...
            'Tool', [6 5 6 5], 'Panel', [6 6 6 6], 'Tab', [10 10 10 10], ...
            'Window', [12 12 12 12], 'DialogButtons', [0 8 0 0])
        Gap = struct('None', 0, 'XXS', 3, 'XS', 4, 'S', 5, 'M', 6, 'L', 8, 'XL', 10, 'XXL', 12)
        Size = struct('StatusRow', 42, 'PreviewRow', 230)
        Color = struct('Marker', [0 0 0], 'Candidate', [0.55 0.55 0.55], 'Solved', [0 0 0], ...
            'Predicted', [0.65 0.65 0.65], 'DefaultOrbit', [0 0.4470 0.7410], ...
            'LabelBackground', [1 1 1])
    end

    methods (Static)
        function row = CenteredRow(parent, rowIndex, heights, shape)
            % a control row centred in a band of PARENT's row ROWINDEX
            % (HEIGHTS = {margin, row, margin})
            band = uigridlayout(parent, [3, 1]);
            band.Layout.Row = rowIndex;
            band.RowHeight = heights;
            band.ColumnWidth = {'1x'};
            band.Padding = SLIP_GUIStyle_Quad.Padding.None;
            band.RowSpacing = SLIP_GUIStyle_Quad.Gap.None;
            row = uigridlayout(band, shape);
            row.Layout.Row = 2;
            row.Padding = SLIP_GUIStyle_Quad.Padding.None;
        end

        function FitScrollContent(scrollPanelHandle, contentPanelHandle, minHeight)
            if ~(isgraphics(scrollPanelHandle) && isgraphics(contentPanelHandle))
                return;
            end

            if isprop(scrollPanelHandle, 'InnerPosition')
                outerPos = scrollPanelHandle.InnerPosition;
            else
                outerPos = scrollPanelHandle.Position;
            end

            contentWidth = max(1, outerPos(3) - 16);
            contentHeight = max(minHeight, outerPos(4) + 1);
            contentPanelHandle.Position = [1, 1, contentWidth, contentHeight];
        end

        function state = OnOff(value)
            if value, state = 'on'; else, state = 'off'; end
        end

        function state = YesNo(isYes)
            if isYes
                state = 'Yes';
            else
                state = 'No';
            end
        end

        function tf = HasGraphics(handleValue)
            tf = ~isempty(handleValue) && any(isgraphics(handleValue));
        end

        function SetText(controlHandle, textValue)
            if isempty(controlHandle) || ~isgraphics(controlHandle)
                return;
            end

            textValue = char(string(textValue));
            if isprop(controlHandle, 'Value')
                controlHandle.Value = textValue;
            elseif isprop(controlHandle, 'Text')
                controlHandle.Text = textValue;
            end
        end

        function textOut = SafeFilename(textIn, fallbackText)
            if nargin < 2 || isempty(fallbackText)
                fallbackText = 'solution';
            end
            % numbers take the file-name form of FileValueToken (2.5 -> 2p5,
            % -0.5 -> n0p5); no other dots; '-' stays (TR-W)
            textOut = regexprep(char(string(textIn)), '(?<=\d)\.(?=\d)', 'p');
            textOut = regexprep(textOut, '(^|_)-(?=\d)', '$1n');
            textOut = regexprep(textOut, '[^\w\-]+', '_');
            textOut = regexprep(textOut, '_+', '_');
            textOut = strtrim(textOut);
            textOut = regexprep(textOut, '^_+|_+$', '');
            if isempty(textOut)
                textOut = fallbackText;
            end
        end
    end
end
