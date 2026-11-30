classdef SLIP_Session_Quad < handle
%SLIP_SESSION_QUAD Shared state of SLIP_Quadruped_GUI.
%   S = SLIP_Session_Quad(DATAFOLDER, EMPTYSOLUTION) holds what the tabs
%   share (the plotted branches and the selected branch are held by the
%   State Plot, SLIP_StatePlot_Quad; the player by SLIP_BranchPlayer_Quad):
%       DataFolder        folder of the branch files (Data Info)
%       CurrentSolution   the selected branch point (cursor selection)
%       HoverSolution     the branch point under the pointer
%       ParameterValues   varying-parameter value of each file of the folder
%       Brightness        line brightness per file (colouring by that value)
%       Colorbar          its colorbar
%       Busy, BusyOwner   a Solve / Continuation run is in progress, and which
%       PauseRequested, StopRequested   Pause / Stop of that run
%   Events: DataFolderChanged, CurrentSolutionChanged, BusyChanged (raised
%   when the value changes).

    properties
        DataFolder = ''
        CurrentSolution = []
        HoverSolution = []
        ParameterValues = []
        Brightness = []
        Colorbar = []
        Busy = false
        BusyOwner = ''
        PauseRequested = false
        StopRequested = false
    end

    events
        DataFolderChanged
        CurrentSolutionChanged
        BusyChanged
    end

    methods
        function obj = SLIP_Session_Quad(dataFolder, emptySolution)
            if nargin >= 1, obj.DataFolder = dataFolder; end
            if nargin >= 2
                obj.CurrentSolution = emptySolution;
                obj.HoverSolution = emptySolution;
            end
        end

        function set.DataFolder(obj, value)
            changed = ~isequal(obj.DataFolder, value);
            obj.DataFolder = value;
            if changed, notify(obj, 'DataFolderChanged'); end
        end

        function set.CurrentSolution(obj, value)
            changed = ~isequal(obj.CurrentSolution, value);
            obj.CurrentSolution = value;
            if changed, notify(obj, 'CurrentSolutionChanged'); end
        end

        function set.Busy(obj, value)
            changed = ~isequal(obj.Busy, value);
            obj.Busy = value;
            if changed, notify(obj, 'BusyChanged'); end
        end
    end
end
