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
        function stop=outputCheck(context,priorOutput,t,y,flag)
            stop=context.odeCheck(t,y,flag);
            if ~isempty(priorOutput)
                value=priorOutput(t,y,flag);
                if ~isempty(value),stop=logical(stop)||any(logical(value));end
            end
        end
    end
end
