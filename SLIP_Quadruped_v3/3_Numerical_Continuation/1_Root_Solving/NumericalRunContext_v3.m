classdef NumericalRunContext_v3 < handle
    %NUMERICALRUNCONTEXT_V3 One deadline and physical-map journal per invocation.
    % Ephemeral collaborator. Persist snapshot(), never this handle.
    properties (SetAccess=private)
        Identity
        StartUTC
        DeadlineUTC
        MaxWallSeconds
        MapAttempts=0
        MapCompleted=0
        MapUnfinished=0
        Records={}
    end
    properties (Access=private)
        Clock
    end
    methods
        function obj=NumericalRunContext_v3(identity,maxWallSeconds)
            validateattributes(maxWallSeconds,{'double'},{'scalar','positive','finite'});
            obj.Identity=char(identity);obj.MaxWallSeconds=maxWallSeconds;obj.Clock=tic;
            t=datetime('now','TimeZone','UTC');obj.StartUTC=char(t);obj.DeadlineUTC=char(t+seconds(maxWallSeconds));
        end
        function check(obj)
            if toc(obj.Clock)>=obj.MaxWallSeconds
                error('NumericalRunContext_v3:Deadline','Shared invocation deadline reached; checkpoint is resumable and scientifically incomplete.');
            end
        end
        function ticket=beginMap(obj)
            obj.check();obj.MapAttempts=obj.MapAttempts+1;obj.MapUnfinished=obj.MapUnfinished+1;
            ticket=obj.MapAttempts;
            obj.Records{ticket}=struct('ticket',ticket,'start_seconds',toc(obj.Clock),'end_seconds',NaN,'completed',false);
        end
        function endMap(obj,ticket,completed)
            if isfinite(obj.Records{ticket}.end_seconds),return;end
            obj.MapUnfinished=obj.MapUnfinished-1;obj.MapCompleted=obj.MapCompleted+double(completed);
            obj.Records{ticket}.end_seconds=toc(obj.Clock);obj.Records{ticket}.completed=logical(completed);
        end
        function stop=odeCheck(obj,~,~,~)
            obj.check();stop=0;
        end
        function out=snapshot(obj)
            out=struct('schema','shared-native-deadline-map-journal-v1','identity',obj.Identity, ...
                'start_utc',obj.StartUTC,'deadline_utc',obj.DeadlineUTC,'max_wall_seconds',obj.MaxWallSeconds, ...
                'elapsed_seconds',toc(obj.Clock),'map_attempts',obj.MapAttempts,'map_completed',obj.MapCompleted, ...
                'map_unfinished',obj.MapUnfinished,'maps',{obj.Records}, ...
                'count_scope','Actual PoincareMap.evaluate entries including independent replay, derivatives and BL lookahead; not outer residual calls. Failed pre-integration entries are retained as attempts.');
        end
    end
    methods (Static)
        function hook=phaseOutputHook(context,phaseElapsed)
            % One existing owner's elapsed threshold; no new clock or prior callback.
            assert(strcmp(class(context),'NumericalRunContext_v3')&&isscalar(context), ...
                'NumericalRunContext_v3:PhaseOutputControl','Supply the existing invocation owner.');
            numericClasses={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64'};
            assert(any(strcmp(class(phaseElapsed),numericClasses))&&~issparse(phaseElapsed), ...
                'NumericalRunContext_v3:PhaseOutputControl','The elapsed threshold must be a native numeric scalar.');
            validateattributes(phaseElapsed,{'numeric'},{'scalar','real','finite','positive'});
            hook=@(t,y,flag)NumericalRunContext_v3.phaseOutputCheck(context,phaseElapsed,t,y,flag);
        end
        function stop=phaseOutputCheck(context,phaseElapsed,~,~,~)
            context.check();
            if context.snapshot().elapsed_seconds>=phaseElapsed
                error('NumericalRunContext_v3:Deadline', ...
                    'The registered phase elapsed threshold was reached under the same invocation owner.');
            end
            stop=0;
        end
        function hook=absoluteBudgetOutputHook(context,limit)
            % Existing current-process absolute limits; no new clock or prior callback.
            assert(strcmp(class(context),'NumericalRunContext_v3')&&isscalar(context), ...
                'NumericalRunContext_v3:AbsoluteOutputControl','Supply the exact existing invocation owner.');
            assert(NumericalRunContext_v3.validAbsoluteOutputLimit(limit), ...
                'NumericalRunContext_v3:AbsoluteOutputControl','Supply exactly two finite native double current-process deadlines.');
            hook=@(t,y,flag)NumericalRunContext_v3.absoluteBudgetOutputCheck(context,limit,t,y,flag);
        end
        function stop=absoluteBudgetOutputCheck(context,limit,~,~,~)
            context.check();
            if posixtime(datetime('now','TimeZone','UTC'))>=limit.deadline_unix_seconds|| ...
                    double(java.lang.System.nanoTime())>=limit.deadline_monotonic_ns
                error('NumericalRunContext_v3:Deadline', ...
                    'An existing absolute child/work deadline was reached under the same invocation owner.');
            end
            stop=0;
        end
        function [recognized,descriptor]=portableOutputControl(value)
            % Pure metadata recognition. Never invoke the callback or create a clock.
            [recognized,descriptor]=NumericalRunContext_v3.portableAbsoluteOutputControl(value);
            if recognized,return,end
            recognized=false;descriptor=struct();
            signature='@(t,y,flag)NumericalRunContext_v3.phaseOutputCheck(context,phaseElapsed,t,y,flag)';
            if isa(value,'function_handle')
                details=functions(value);
                if ~isfield(details,'type')||~strcmp(details.type,'anonymous')|| ...
                        ~isfield(details,'function')||~strcmp(details.function,signature)|| ...
                        ~strcmp(func2str(value),signature)||~isfield(details,'file')||isempty(details.file)
                    return
                end
                actual=char(java.io.File(details.file).getCanonicalPath());
                ownerFile=char(java.io.File([mfilename('fullpath') '.m']).getCanonicalPath());
                if ~strcmp(actual,ownerFile),return,end
                if ~isfield(details,'workspace')||~iscell(details.workspace)||numel(details.workspace)~=1|| ...
                        ~isstruct(details.workspace{1})||~isscalar(details.workspace{1})
                    return
                end
                captured=details.workspace{1};
                if ~isequal(sort(fieldnames(captured)),sort({'context';'phaseElapsed'}))|| ...
                        ~strcmp(class(captured.context),'NumericalRunContext_v3')||~isscalar(captured.context)
                    return
                end
                phase=captured.phaseElapsed;
                numericClasses={'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64'};
                if ~any(strcmp(class(phase),numericClasses))||issparse(phase)||~isscalar(phase)|| ...
                        ~isreal(phase)||~isfinite(phase)||phase<=0
                    return
                end
                descriptor=struct('source_class','function_handle','name',func2str(value), ...
                    'closure_available',false,'execution_role','phase-budget-only-v1');
                recognized=true;
            elseif isstruct(value)&&isscalar(value)&& ...
                    isequal(sort(fieldnames(value)),sort({'source_class';'name';'closure_available';'execution_role'}))
                if ischar(value.source_class)&&isrow(value.source_class)&&strcmp(value.source_class,'function_handle')&& ...
                        ischar(value.name)&&isrow(value.name)&&strcmp(value.name,signature)&& ...
                        isequal(value.closure_available,false)&&ischar(value.execution_role)&&isrow(value.execution_role)&& ...
                        strcmp(value.execution_role,'phase-budget-only-v1')
                    descriptor=value;recognized=true;
                end
            end
        end
        function stop=outputCheck(context,priorOutput,t,y,flag)
            stop=context.odeCheck(t,y,flag);
            if ~isempty(priorOutput)
                value=priorOutput(t,y,flag);
                if ~isempty(value),stop=logical(stop)||any(logical(value));end
            end
        end
    end
    methods (Static,Access=private)
        function valid=validAbsoluteOutputLimit(limit)
            valid=isstruct(limit)&&isscalar(limit)&& ...
                isequal(sort(fieldnames(limit)),sort({'deadline_unix_seconds';'deadline_monotonic_ns'}));
            if ~valid,return,end
            for key={'deadline_unix_seconds','deadline_monotonic_ns'}
                value=limit.(key{1});
                if ~strcmp(class(value),'double')||issparse(value)||~isscalar(value)|| ...
                        ~isreal(value)||~isfinite(value)
                    valid=false;return
                end
            end
        end
        function [recognized,descriptor]=portableAbsoluteOutputControl(value)
            recognized=false;descriptor=struct();
            signature='@(t,y,flag)NumericalRunContext_v3.absoluteBudgetOutputCheck(context,limit,t,y,flag)';
            if isa(value,'function_handle')
                details=functions(value);
                if ~isfield(details,'type')||~strcmp(details.type,'anonymous')|| ...
                        ~isfield(details,'function')||~strcmp(details.function,signature)|| ...
                        ~strcmp(func2str(value),signature)||~isfield(details,'file')||isempty(details.file)
                    return
                end
                actual=char(java.io.File(details.file).getCanonicalPath());
                ownerFile=char(java.io.File([mfilename('fullpath') '.m']).getCanonicalPath());
                if ~strcmp(actual,ownerFile),return,end
                if ~isfield(details,'workspace')||~iscell(details.workspace)||numel(details.workspace)~=1|| ...
                        ~isstruct(details.workspace{1})||~isscalar(details.workspace{1})
                    return
                end
                captured=details.workspace{1};
                if ~isequal(sort(fieldnames(captured)),sort({'context';'limit'}))|| ...
                        ~strcmp(class(captured.context),'NumericalRunContext_v3')||~isscalar(captured.context)|| ...
                        ~NumericalRunContext_v3.validAbsoluteOutputLimit(captured.limit)
                    return
                end
                descriptor=struct('source_class','function_handle','name',func2str(value), ...
                    'closure_available',false,'execution_role','absolute-budget-only-v1');
                recognized=true;
            elseif isstruct(value)&&isscalar(value)&& ...
                    isequal(sort(fieldnames(value)),sort({'source_class';'name';'closure_available';'execution_role'}))
                if ischar(value.source_class)&&isrow(value.source_class)&&strcmp(value.source_class,'function_handle')&& ...
                        ischar(value.name)&&isrow(value.name)&&strcmp(value.name,signature)&& ...
                        islogical(value.closure_available)&&isscalar(value.closure_available)&& ...
                        isequal(value.closure_available,false)&&ischar(value.execution_role)&&isrow(value.execution_role)&& ...
                        strcmp(value.execution_role,'absolute-budget-only-v1')
                    descriptor=value;recognized=true;
                end
            end
        end
    end
end
