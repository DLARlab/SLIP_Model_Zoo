classdef SLIP_BranchPlayer_Quad < handle
%SLIP_BRANCHPLAYER_QUAD One player along a branch: index, speed, Play / Pause.
%   P = SLIP_BranchPlayer_Quad(CALLBACKS, OPTIONS) steps through the columns
%   of a branch with a timer, one column every max(0.02, 10^-Speed) seconds
%   (Speed is the playing-speed slider value, 1 slow to 3 fast).
%   CALLBACKS (function handles, each optional):
%       CountFcn()                 columns of the branch now; 0 stops the player
%       StartFcn()                 on Play, before the timer starts
%       StepFcn(INDEX)             show column INDEX (it reports back with P.setIndex)
%       FrameFcn()                 after the first column and after each step
%                                  (e.g. append a GIF frame)
%       StopFcn(COMPLETED, WASPLAYING)  after every stop (COMPLETED: end of the branch)
%       ErrorFcn(MESSAGE)          Play failed or the timer stopped with an error
%   OPTIONS fields: Name ('Playback'), used in the error message.
%
%   P.play()         start (nothing happens while playing)
%   P.stop(COMPLETED) stop; always calls StopFcn
%   P.setIndex(I), P.setSpeed(V), P.BranchName = NAME (the branch being played)
%   P.Index, P.Playing, P.Speed, P.period()
%
%   SLIP_PlayerPanel_Quad shows the controls. In SLIP_Quadruped_GUI one
%   player drives the Oscillator Plot and Floquet tabs.

    properties (SetAccess = private)
        Index = 1
        Playing = false
        Speed = 2
    end

    properties
        BranchName = ''
        Callbacks = struct()
        Name = 'Playback'
    end

    properties (Access = private)
        Timer = []
    end

    methods
        function obj = SLIP_BranchPlayer_Quad(callbacks, options)
            if nargin >= 1 && ~isempty(callbacks), obj.Callbacks = callbacks; end
            if nargin >= 2 && isfield(options, 'Name'), obj.Name = options.Name; end
        end

        function delete(obj)
            obj.deleteTimer();
        end

        function setIndex(obj, index)
            obj.Index = index;
        end

        function setSpeed(obj, value)
            obj.Speed = value;
        end

        function value = period(obj)
            value = max(0.02, 10^-obj.Speed);
        end

        function play(obj)
            if obj.Playing
                return;
            end
            obj.Playing = true;
            obj.call('StartFcn');
            try
                obj.call('FrameFcn');
                obj.Timer = timer('ExecutionMode', 'fixedSpacing', 'BusyMode', 'drop', ...
                    'Period', obj.period(), 'TimerFcn', @(~, ~) obj.tick(), ...
                    'ErrorFcn', @(~, e) obj.timerError(e));
                start(obj.Timer);
            catch ME
                obj.stop(false);
                obj.call('ErrorFcn', ME.message);
            end
        end

        function stop(obj, completed)
            if nargin < 2, completed = false; end
            wasPlaying = obj.Playing;
            obj.Playing = false;
            obj.deleteTimer();
            obj.call('StopFcn', completed, wasPlaying);
        end
    end

    methods (Access = private)
        function tick(obj)
            if ~obj.Playing
                obj.stop(false);
                return;
            end
            count = obj.count();
            if count < 1
                obj.stop(false);
                return;
            end
            if obj.Index >= count
                obj.stop(true);
                return;
            end
            obj.call('StepFcn', obj.Index + 1);
            obj.call('FrameFcn');
            if obj.Index >= count
                obj.stop(true);
            end
        end

        function timerError(obj, eventData)
            message = sprintf('%s stopped unexpectedly.', obj.Name);
            try, message = eventData.Data.Message; catch, end %#ok<NOCOMMA>
            obj.stop(false);
            obj.call('ErrorFcn', message);
        end

        function value = count(obj)
            value = 0;
            if isfield(obj.Callbacks, 'CountFcn') && ~isempty(obj.Callbacks.CountFcn)
                value = obj.Callbacks.CountFcn();
            end
        end

        function deleteTimer(obj)
            if ~isempty(obj.Timer)
                try, stop(obj.Timer); catch, end %#ok<NOCOMMA>
                try, delete(obj.Timer); catch, end %#ok<NOCOMMA>
                obj.Timer = [];
            end
        end

        function call(obj, name, varargin)
            if isfield(obj.Callbacks, name) && ~isempty(obj.Callbacks.(name))
                obj.Callbacks.(name)(varargin{:});
            end
        end
    end
end
