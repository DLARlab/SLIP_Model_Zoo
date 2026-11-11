function audit=ContactViabilityAudit_v3(source,options)
%CONTACTVIABILITYAUDIT_V3 Necessary TD viability on recorded physical events.
% Observes the existing reset; does not change contact laws. A numerical
% outward-reset finding is separated from root-localization/reset failure.
if nargin<2,options=struct();end
o=struct('SurfaceTolerance',1e-8,'RadialRateTolerance',1e-8, ...
    'StanceRateTolerance',1e-8,'Parameter',[]);
for key=fieldnames(options).'
    assert(isfield(o,key{1}),'ContactViabilityAudit:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
for key={'SurfaceTolerance','RadialRateTolerance','StanceRateTolerance'}
    validateattributes(o.(key{1}),{'numeric'},{'scalar','real','positive','finite'});
end
data=HybridCycleData_v3.unpack(source);p=data.parameter;
if isempty(p),p=o.Parameter;end
s=data.schema;p=s.validateParameter(p);e=s.expandParameters(p);
guards=GuardFunctions_v3(s);reset=ResetMap_v3(s);flow=ContinuousDynamics_v3(s);
events=HybridCycleData_v3.physicalEvents(data);records={};failures={};
for k=1:numel(events)
    event=events(k);if event.kind~="touchdown",continue;end
    row=data.history(event.history_index);leg=event.leg_index;
    try
        xm=s.validateState(row.state_before);xp=s.validateState(row.state_after);
        qm=s.validateMode(row.mode_before);qp=s.validateMode(row.mode_after);
        theta=xp(s.State.phi)+xp(s.Leg.AngleIndices(leg));
        hx=xp(s.State.dx)-e.s(leg)*sin(xp(s.State.phi))*xp(s.State.dphi);
        hy=xp(s.State.dy)+e.s(leg)*cos(xp(s.State.phi))*xp(s.State.dphi);
        radial=hy*cos(theta)-hx*sin(theta);onSurfaceSlope=cos(theta)*radial;
        gm=guards.legValues(xm,p);gp=guards.legValues(xp,p);
        fm=flow.evaluate(row.time,xm,qm,p);fp=flow.evaluate(row.time,xp,qp,p);
        slopesMinus=guards.legLieDerivatives(xm,fm,p);slopesPlus=guards.legLieDerivatives(xp,fp,p);
        projectionError=abs(xp(s.Leg.RateIndices(leg))-reset.projectedAngularRate(xm,leg,p));
        continuous=setdiff(1:14,s.Leg.RateIndices);continuousError=norm(xp(continuous)-xm(continuous),inf);
        modeConsistent=~qm(leg)&&qp(leg);
        localized=max(abs([gm(leg),gp(leg)]))<=o.SurfaceTolerance;
        resetConsistent=modeConsistent&&projectionError<=o.StanceRateTolerance&&continuousError<=o.StanceRateTolerance;
        downward=cos(theta)>0;outward=radial>o.RadialRateTolerance;
        equality=abs(radial)<=o.RadialRateTolerance;
        if ~localized,status='event_localization_failure';
        elseif ~resetConsistent,status='reset_or_mode_inconsistency';
        elseif ~downward,status='outside_downward_leg_chart';
        elseif outward,status='strict_outward_at_localized_touchdown';
        elseif equality,status='equality_or_unresolved_requires_higher_order';
        else,status='compressive_post_reset_direction';end
        records{end+1}=struct('time',row.time,'history_index',event.history_index, ...
            'leg_index',leg,'leg_name',s.Leg.Names{leg},'status',status, ...
            'guard_minus',gm(leg),'guard_plus',gp(leg),'surface_localized',localized, ...
            'incoming_guard_slope',slopesMinus(leg),'post_reset_radial_rate',radial, ...
            'surface_post_reset_guard_slope',onSurfaceSlope, ...
            'actual_post_reset_guard_slope',slopesPlus(leg), ...
            'surface_identity_defect',abs(onSurfaceSlope-slopesPlus(leg)), ...
            'projected_rate_error',projectionError,'continuous_reset_error',continuousError, ...
            'reset_consistent',resetConsistent,'downward_chart',downward, ...
            'strict_outward_localized',localized&&resetConsistent&&downward&&outward, ...
            'higher_order_required',localized&&resetConsistent&&downward&&equality, ...
            'mathematical_violation_proved',false); %#ok<AGROW>
    catch err
        failures{end+1}=struct('history_index',event.history_index,'identifier',err.identifier,'message',err.message); %#ok<AGROW>
    end
end
if isempty(records)
    outward=false;localization=false;resetFailure=false;chartFailure=false;higher=false;
else
    outward=cellfun(@(r)r.strict_outward_localized,records);
    localization=cellfun(@(r)~r.surface_localized,records);
    resetFailure=cellfun(@(r)~r.reset_consistent,records);
    chartFailure=cellfun(@(r)~r.downward_chart,records);
    higher=cellfun(@(r)r.higher_order_required,records);
end
audit=struct('schema','physical-touchdown-viability-audit-v1','options',o, ...
    'touchdown_count',sum(string({events.kind})=="touchdown"),'records',{records}, ...
    'inspection_failures',{failures},'inspection_complete',isempty(failures), ...
    'strict_outward_count',sum(outward),'localization_failure_count',sum(localization), ...
    'reset_failure_count',sum(resetFailure),'chart_failure_count',sum(chartFailure), ...
    'higher_order_unresolved_count',sum(higher), ...
    'necessary_viability_passed',isempty(failures)&&~any(outward|localization|resetFailure|chartFailure), ...
    'scope','Necessary numerical TD-direction audit. Equality needs higher-order/path evidence. Localized outward results require integration/event refinement before a physical endpoint claim; no mathematical proof or contact-law change.');
end
