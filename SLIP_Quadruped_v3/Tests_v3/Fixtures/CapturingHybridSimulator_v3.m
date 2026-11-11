classdef CapturingHybridSimulator_v3 < HybridSimulator_v3
    %CAPTURINGHYBRIDSIMULATOR_V3 Diagnostic observer of the production simulator.
    % No flow, event location, reset, tolerance or restart rule is replaced.
    % FailurePolicy=return exposes the original rejected raw segment; the
    % existing PoincareMap still rejects every failed propagation.
    properties (SetAccess=private)
        Journal
    end
    methods
        function obj=CapturingHybridSimulator_v3(settings,journal)
            assert(isa(journal,'containers.Map'));
            settings.FailurePolicy='return';
            obj@HybridSimulator_v3(settings);obj.Journal=journal;
        end
        function [trajectory,result,restartOut]=simulate(obj,system,x,q,p,tspan,options,restartIn,resourceCheck)
            if nargin<9,resourceCheck=[];end
            if nargin<8,restartIn=[];end
            if nargin<7||isempty(options),options=struct();end
            options.FailurePolicy='return';
            before=CapturingHybridSimulator_v3.arming(restartIn);
            [trajectory,result,restartOut]=simulate@HybridSimulator_v3(obj,system,x,q,p,tspan,options,restartIn,resourceCheck);
            stop=struct();if isfield(options,'StopCondition'),stop=CapturingHybridSimulator_v3.fields(options.StopCondition, ...
                {'name','index','state_index','value','level','direction','type','kind'});end
            entry=struct('input_tspan',tspan,'input_state',x,'input_mode',q,'physical_parameter',p, ...
                'stop',stop,'input_arming',before,'output_arming',CapturingHybridSimulator_v3.arming(restartOut), ...
                'settings',CapturingHybridSimulator_v3.fields(obj.Options,{'RelTol','AbsTol','MaxStep', ...
                'EventValueTolerance','EventTimeTolerance','SimultaneousTimeTolerance','ArmingTolerance','FailurePolicy'}), ...
                'trajectory',struct('time',trajectory.time,'state',trajectory.state,'mode',trajectory.mode, ...
                'event_history',trajectory.event_history), ...
                'execution',CapturingHybridSimulator_v3.fields(result,{'success','admissible','final_time','final_state','final_mode', ...
                'failure','touchdown_diagnostics','touchdown_diagnostic_failures','earliest_contact_obstruction','arming_restart_diagnostics','guard_pocket_diagnostics'}));
            entries=obj.Journal('calls');entries{end+1}=CapturingHybridSimulator_v3.plain(entry);obj.Journal('calls')=entries;
        end
    end
    methods (Static,Access=private)
        function out=arming(context)
            out=CapturingHybridSimulator_v3.fields(context,{'schema','phase','time','state','mode','parameter', ...
                'guard_rows','stop_rows','offered_guard_ids','offered_stop_ids','accepted_auxiliary_guard_ids','accepted_auxiliary_stop_ids'});
        end
        function out=fields(value,names)
            out=struct();if ~isstruct(value)||~isscalar(value),return;end
            for k=1:numel(names),if isfield(value,names{k}),out.(names{k})=value.(names{k});end,end
        end
        function out=plain(value)
            if isstruct(value)
                out=value;names=fieldnames(value);
                for j=1:numel(value),for k=1:numel(names),out(j).(names{k})=CapturingHybridSimulator_v3.plain(value(j).(names{k}));end,end
            elseif iscell(value)
                out=cell(size(value));for j=1:numel(value),out{j}=CapturingHybridSimulator_v3.plain(value{j});end
            elseif isa(value,'function_handle')
                out=struct('diagnostic_runtime_callback_omitted',func2str(value));
            elseif isstring(value)
                out=value;
            elseif isobject(value)
                out=struct('diagnostic_runtime_collaborator_omitted',class(value));
            else,out=value;
            end
        end
    end
end
