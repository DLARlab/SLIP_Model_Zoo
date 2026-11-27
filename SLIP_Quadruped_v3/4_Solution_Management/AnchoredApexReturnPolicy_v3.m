classdef AnchoredApexReturnPolicy_v3 < ReturnPolicyBase_v3
    %ANCHOREDAPEXRETURNPOLICY_V3 First eligible hit in one immutable chart.
    % Configuration is a constructor-only comparison datum, never a trial
    % closure target. The simulator still owns all physical guards/resets.
    properties (SetAccess=private)
        Configuration
    end
    properties (Access=private)
        ChartIdentity
    end
    methods
        function obj=AnchoredApexReturnPolicy_v3(configuration)
            assert(nargin==1,'AnchoredApexReturnPolicy_v3:Configuration','Supply the complete explicit configuration.');
            AnchoredApexReturnPolicy_v3.validateConfiguration(configuration);
            obj.Name='anchored-apex-return';obj.Configuration=configuration;
            obj.ChartIdentity=['anchored-apex-local-v1:' C1ScientificDigest_v3(configuration)];
        end
        function state=initialize(obj,initialMode,context)
            c=obj.Configuration;
            required={'initial_time','initial_state','parameter','section_name','canonical_initial_state', ...
                'section_geometry','map_numerics','initial_enabled_guard_interior'};
            assert(isstruct(context)&&isscalar(context)&&all(isfield(context,required)), ...
                'AnchoredApexReturnPolicy_v3:Context','Use the explicit anchored PoincareMap context.');
            assert(strcmp(context.map_numerics.schema,'anchored-apex-map-numerics-v1')&& ...
                strcmp(context.section_geometry.schema,'poincare-section-geometry-descriptor-v1'), ...
                'AnchoredApexReturnPolicy_v3:Context','Unknown plain geometry/numerical context schema.');
            validateattributes(context.map_numerics.MaxReturnTime,{'numeric'},{'scalar','real','finite','positive'});
            validateattributes(context.map_numerics.MaxSectionCrossings,{'numeric'},{'scalar','real','finite','positive','integer'});
            validateattributes(context.map_numerics.MaxCycleEvents,{'numeric'},{'scalar','real','finite','positive','integer'});
            validateattributes(context.section_geometry.numerical.ValueTolerance,{'numeric'},{'scalar','real','finite','positive'});
            validateattributes(context.section_geometry.numerical.DerivativeTolerance,{'numeric'},{'scalar','real','finite','positive'});
            assert(isequal(logical(initialMode(:)),c.InitialMode),'AnchoredApexReturnPolicy_v3:InitialMode', ...
                'This correction owns one fixed initial mode; a neighboring mode is another chart.');
            assert(context.initial_time==c.MapInitialTime&&context.map_numerics.InitialTime==c.MapInitialTime&& ...
                context.map_numerics.ArmTolerance==c.MapArmTolerance&& ...
                context.map_numerics.MaxReturnTime>c.ReturnTimeWindow(2), ...
                'AnchoredApexReturnPolicy_v3:MapNumerics','Actual map must cover the window and retain its declared section arming/time origin.');
            d=context.section_geometry;
            assert(d.recognized_builtin_apex&&isequaln(d.geometry,c.SectionGeometry), ...
                'AnchoredApexReturnPolicy_v3:Geometry','Only the exact declared built-in value/derivative/projection geometry is supported.');
            p=context.parameter(:);parameterMatch=isempty(c.FixedParameterIndices)|| ...
                (all(c.FixedParameterIndices<=numel(p))&&isequaln(p(c.FixedParameterIndices),c.FixedParameterValues));
            assert(parameterMatch, ...
                'AnchoredApexReturnPolicy_v3:PhysicalParameter','Declared physical parameters changed; augmented energy is not a physical map parameter.');
            a=context.canonical_initial_state(:);assert(numel(a)==numel(c.AnchorState)&&all(isfinite(a)), ...
                'AnchoredApexReturnPolicy_v3:InitialState','Expected the complete finite canonical initial state.');
            distance=norm((a(c.NonGaugeIndices)-c.AnchorState(c.NonGaugeIndices))./c.CoordinateScale);
            assert(distance<c.InitialRadius,'AnchoredApexReturnPolicy_v3:InitialDomain','Initial trial is outside the frozen chart ball; no recentering.');
            memory=context.initial_enabled_guard_interior;
            assert(AnchoredApexReturnPolicy_v3.validMemory(memory)&& ...
                isequal(logical(memory.mode(:)),c.InitialMode), ...
                'AnchoredApexReturnPolicy_v3:InitialMemory','Initial enabled guards must have strict canonical interior flags; arbitrary live memory is not inferred.');
            state=initialize@ReturnPolicyBase_v3(obj,initialMode,context);
            state.chart_identity=obj.ChartIdentity;state.initial_anchor_distance=distance;
        end
    end
    methods (Access=protected)
        function [accepted,diagnostics]=acceptCandidate(obj,candidate,state)
            c=obj.Configuration;
            required={'time','state','canonical_state','section_derivative','enabled_guard_interior'};
            assert(all(isfield(candidate,required)),'AnchoredApexReturnPolicy_v3:Candidate','Incomplete anchored crossing evidence.');
            a=candidate.canonical_state(:);assert(numel(a)==numel(c.AnchorState)&&all(isfinite(a))&& ...
                isscalar(candidate.time)&&isfinite(candidate.time)&& ...
                isscalar(candidate.section_derivative)&&isfinite(candidate.section_derivative), ...
                'AnchoredApexReturnPolicy_v3:Candidate','Candidate state/time/orientation must be finite.');
            elapsed=candidate.time-state.context.initial_time;
            assert(elapsed>0,'AnchoredApexReturnPolicy_v3:Candidate','Return time must be strictly positive.');
            distance=norm((a(c.NonGaugeIndices)-c.AnchorState(c.NonGaugeIndices))./c.CoordinateScale);
            inWindow=elapsed>c.ReturnTimeWindow(1)&&elapsed<c.ReturnTimeWindow(2);
            inBall=distance<c.ReturnRadius;
            modeClosed=isequal(logical(candidate.mode(:)),c.InitialMode);
            downward=-candidate.section_derivative>state.context.section_geometry.numerical.DerivativeTolerance;
            memory=candidate.enabled_guard_interior;initial=state.context.initial_enabled_guard_interior;
            memoryClosed=AnchoredApexReturnPolicy_v3.validMemory(memory)&& ...
                isequal(logical(memory.mode(:)),c.InitialMode)&& ...
                isequaln(memory.enabled_guard_ids,initial.enabled_guard_ids)&& ...
                isequaln(memory.enabled_guard_keys,initial.enabled_guard_keys)&& ...
                isequal(memory.canonical_enabled_armed_flags,initial.canonical_enabled_armed_flags);
            [count,boundary,rows]=AnchoredApexReturnPolicy_v3.countPhysicalBL( ...
                candidate.event_history,state.context.initial_time,candidate.time,c.BoundaryTimeTolerance);
            if count>c.RequiredBLTouchdowns
                error('AnchoredApexReturnPolicy_v3:OccurrenceLost','More than the registered physical BL touchdown count has already occurred.');
            end
            accepted=inWindow&&inBall&&modeClosed&&downward&&memoryClosed&& ...
                ~boundary&&count==c.RequiredBLTouchdowns;
            reason='candidate is outside the frozen return-time window';
            if inWindow
                reason='candidate is outside the frozen return-state ball';
                if inBall
                    if ~modeClosed,reason='right-continuous mode differs from the fixed chart';
                    elseif ~downward,reason='downward transversality is unavailable';
                    elseif ~memoryClosed,reason='canonical enabled-guard interior flags do not close';
                    elseif boundary,reason='physical contact is section-coincident or boundary-time unresolved';
                    elseif count~=c.RequiredBLTouchdowns,reason='registered physical BL touchdown count has not been reached';
                    else,reason='first eligible chronological hit in the frozen space-time chart';end
                end
            end
            chart=struct('schema','anchored-apex-section-chart-v1','id',obj.ChartIdentity, ...
                'geometry','built-in downward coordinate apex','crossing_orientation',-1, ...
                'boundary_ownership','post-reset/right-continuous', ...
                'translational_gauge','system.canonicalizeState and fixed Configuration.NonGaugeIndices', ...
                'configuration_C1',C1ScientificDigest_v3(c),'BL_touchdowns_per_return',c.RequiredBLTouchdowns, ...
                'contact_mode',candidate.mode,'time_translation',elapsed,'return_multiplicity',candidate.index, ...
                'return_selection','first-eligible-in-frozen-space-time-chart','later_hits_not_examined',true, ...
                'runtime_unique_window_certificate',false,'local_domain','Conditional regular hybrid execution and isolated first hit; chosen radius is not a uniform certificate.');
            diagnostics=struct('complete',accepted,'reason',reason,'mode_closed',modeClosed, ...
                'BL_touchdown_count',count,'registered_BL_touchdown_count',c.RequiredBLTouchdowns, ...
                'BL_count_interval','(initial_time,candidate.time]','physical_history_rows',{rows}, ...
                'section_contact_boundary',boundary,'elapsed_return_time',elapsed,'inside_frozen_window',inWindow, ...
                'anchor_distance',distance,'initial_anchor_distance',state.initial_anchor_distance, ...
                'inside_frozen_return_ball',inBall,'downward_transverse',downward, ...
                'canonical_enabled_guard_interior_closed',memoryClosed, ...
                'initial_enabled_guard_interior',initial,'returned_enabled_guard_interior',memory, ...
                'arbitrary_live_memory_equivalence_claimed',false,'closure_used_for_selection',false, ...
                'later_hits_not_examined',true,'runtime_unique_window_certificate',false, ...
                'return_multiplicity',candidate.index,'section_chart',chart);
        end
    end
    methods (Static,Access=private)
        function validateConfiguration(c)
            names={'Schema';'AnchorState';'NonGaugeIndices';'CoordinateScale';'InitialMode';'InitialRadius'; ...
                'ReturnRadius';'ReturnTimeWindow';'RequiredBLTouchdowns';'FixedParameterIndices';'FixedParameterValues'; ...
                'SectionGeometry';'MapArmTolerance';'MapInitialTime';'BoundaryTimeTolerance';'MemoryRule';'NumericalAuthority';'Provenance'};
            AnchoredApexReturnPolicy_v3.exact(c,names);
            assert(strcmp(c.Schema,'anchored-apex-return-policy-configuration-v1')&& ...
                strcmp(c.MemoryRule,'enabled-guard-interior-v1'),'AnchoredApexReturnPolicy_v3:Configuration','Unknown configuration or memory rule.');
            validateattributes(c.AnchorState,{'numeric'},{'real','finite','column','nonempty'});
            validateattributes(c.NonGaugeIndices,{'numeric'},{'real','finite','column','nonempty','integer','positive'});
            assert(numel(unique(c.NonGaugeIndices))==numel(c.NonGaugeIndices)&&max(c.NonGaugeIndices)<=numel(c.AnchorState));
            validateattributes(c.CoordinateScale,{'numeric'},{'real','finite','column','positive'});
            assert(numel(c.CoordinateScale)==numel(c.NonGaugeIndices));
            assert(islogical(c.InitialMode)&&iscolumn(c.InitialMode)&&numel(c.InitialMode)==4, ...
                'AnchoredApexReturnPolicy_v3:Configuration','Registered BL identity uses a four-leg logical initial mode.');
            validateattributes(c.InitialRadius,{'numeric'},{'real','finite','scalar','positive'});
            validateattributes(c.ReturnRadius,{'numeric'},{'real','finite','scalar','positive'});
            validateattributes(c.ReturnTimeWindow,{'numeric'},{'real','finite','column','numel',2,'positive'});
            assert(c.ReturnTimeWindow(1)<c.ReturnTimeWindow(2));
            assert(isequal(c.RequiredBLTouchdowns,1),'AnchoredApexReturnPolicy_v3:Configuration','This policy epoch registers exactly one physical BL touchdown.');
            i=c.FixedParameterIndices;v=c.FixedParameterValues;
            assert(isnumeric(i)&&isreal(i)&&(isempty(i)||iscolumn(i))&&all(isfinite(i))&&all(i==fix(i))&&all(i>0)&& ...
                numel(unique(i))==numel(i)&&isnumeric(v)&&isreal(v)&&(isempty(v)||iscolumn(v))&&numel(i)==numel(v)&&~any(isnan(v)));
            g=c.SectionGeometry;AnchoredApexReturnPolicy_v3.exact(g,{'schema';'kind';'state_coordinate';'direction';'value_definition';'derivative_definition';'projection_definition'});
            assert(strcmp(g.schema,'poincare-builtin-apex-geometry-v1')&&strcmp(g.kind,'coordinate-downward-apex')&& ...
                g.direction==-1&&strcmp(g.value_definition,'state-coordinate')&& ...
                strcmp(g.derivative_definition,'active-system-flow-coordinate')&&strcmp(g.projection_definition,'set-coordinate-zero'));
            validateattributes(g.state_coordinate,{'numeric'},{'real','finite','scalar','integer','positive','<=',numel(c.AnchorState)});
            assert(c.AnchorState(g.state_coordinate)==0,'AnchoredApexReturnPolicy_v3:Configuration','Anchor must already lie on the declared coordinate apex; this constructor does not project it.');
            validateattributes(c.MapArmTolerance,{'numeric'},{'real','finite','scalar','positive'});
            validateattributes(c.MapInitialTime,{'numeric'},{'real','finite','scalar'});
            validateattributes(c.BoundaryTimeTolerance,{'numeric'},{'real','finite','scalar','positive'});
            n=c.NumericalAuthority;AnchoredApexReturnPolicy_v3.exact(n,{'Schema';'ReferenceMapOptions';'ProfileScope'});
            assert(strcmp(n.Schema,'anchored-apex-numerical-authority-v1')&&AnchoredApexReturnPolicy_v3.text(n.ProfileScope));
            r=n.ReferenceMapOptions;AnchoredApexReturnPolicy_v3.exact(r,{'MaxReturnTime';'MaxSectionCrossings';'MaxCycleEvents';'ArmTolerance';'InitialTime'});
            validateattributes(r.MaxReturnTime,{'numeric'},{'real','finite','scalar','positive'});
            validateattributes(r.MaxSectionCrossings,{'numeric'},{'real','finite','scalar','integer','positive'});
            validateattributes(r.MaxCycleEvents,{'numeric'},{'real','finite','scalar','integer','positive'});
            assert(r.MaxReturnTime>c.ReturnTimeWindow(2)&&r.ArmTolerance==c.MapArmTolerance&&r.InitialTime==c.MapInitialTime);
            assert(isstruct(c.Provenance)&&isscalar(c.Provenance));AnchoredApexReturnPolicy_v3.plain(c.Provenance,0);
        end
        function yes=validMemory(m)
            yes=isstruct(m)&&isscalar(m)&&isfield(m,'schema')&&strcmp(m.schema,'enabled-guard-interior-context-v1')&& ...
                isfield(m,'canonical_enabled_flags_determined')&&isequal(m.canonical_enabled_flags_determined,true)&& ...
                isfield(m,'canonical_enabled_armed_flags')&&islogical(m.canonical_enabled_armed_flags)&& ...
                (isempty(m.canonical_enabled_armed_flags)||isvector(m.canonical_enabled_armed_flags))&& ...
                all(m.canonical_enabled_armed_flags(:))&& ...
                isfield(m,'enabled_guard_ids')&&iscell(m.enabled_guard_ids)&&isfield(m,'enabled_guard_keys')&&iscell(m.enabled_guard_keys)&& ...
                numel(m.enabled_guard_ids)==numel(m.canonical_enabled_armed_flags)&& ...
                numel(m.enabled_guard_keys)==numel(m.enabled_guard_ids)&&isfield(m,'mode');
        end
        function [count,boundary,rows]=countPhysicalBL(history,t0,t1,tolerance)
            count=0;boundary=false;rows={};schema=QuadrupedSchema_v3.shared();
            for k=1:numel(history)
                e=history(k);if isfield(e,'is_stop')&&e.is_stop,continue,end
                if isfield(e,'metadata')&&isstruct(e.metadata)
                    m=e.metadata;
                    if (isfield(m,'is_physical')&&~m.is_physical)||(isfield(m,'is_arming')&&m.is_arming)|| ...
                            (isfield(m,'diagnostic_only')&&m.diagnostic_only),continue,end
                end
                assert(isfield(e,'time')&&isscalar(e.time)&&isfinite(e.time)&&e.time>=t0-tolerance&&e.time<=t1+tolerance, ...
                    'AnchoredApexReturnPolicy_v3:History','Physical history must belong to the current chronological interval.');
                near=abs(e.time-t0)<=tolerance||abs(e.time-t1)<=tolerance;boundary=boundary||near;
                [leg,kind]=HybridCycleData_v3.eventIdentity(e,schema);isBL=isequal(leg,1)&&kind=="touchdown";
                counted=isBL&&e.time>t0&&e.time<=t1;if counted,count=count+1;end
                nativeIndex=[];if isfield(e,'index'),nativeIndex=e.index;end
                rows{end+1}=struct('history_index',k,'native_event_index',nativeIndex,'time',e.time,'leg',leg,'kind',kind, ...
                    'BL_touchdown_counted',counted,'endpoint_time_unresolved',near); %#ok<AGROW>
            end
        end
        function exact(x,n)
            assert(isstruct(x)&&isscalar(x)&&isequal(sort(fieldnames(x)),sort(n(:))), ...
                'AnchoredApexReturnPolicy_v3:Configuration','Missing or unknown configuration fields.');
        end
        function yes=text(x),yes=(ischar(x)&&isrow(x)&&~isempty(x))||(isstring(x)&&isscalar(x)&&~ismissing(x)&&strlength(x)>0);end
        function plain(x,depth)
            assert(depth<=32&&numel(x)<=4096,'AnchoredApexReturnPolicy_v3:Provenance','Bounded plain provenance required.');
            if isstruct(x),for j=1:numel(x),for n=fieldnames(x).',AnchoredApexReturnPolicy_v3.plain(x(j).(n{1}),depth+1);end,end
            elseif iscell(x),for j=1:numel(x),AnchoredApexReturnPolicy_v3.plain(x{j},depth+1);end
            else,assert((isnumeric(x)&&~issparse(x))||islogical(x)||ischar(x)||isstring(x), ...
                    'AnchoredApexReturnPolicy_v3:Provenance','Runtime objects/callbacks are not a pure configuration.');end
        end
    end
end
