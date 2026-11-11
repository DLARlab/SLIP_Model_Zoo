function audit=PKBoundingSectorAudit_v3(orbit,report,context,options)
%PKBOUNDINGSECTORAUDIT_V3 Paired physical directional acquisition at PK.
% No common C1/C2, invariant four-dimensional block, Floquet spectrum,
% stability, bifurcation theorem or attachment is certified by this audit.
if nargin<3,context=[];end
if nargin<4,options=struct();end
root=fileparts(mfilename('fullpath'));addpath(root);V3AddPaths_v3(root);
o=struct('Steps',[1e-4 5e-5 2.5e-5],'Profiles',{{ ...
    struct('RelTol',1e-11,'AbsTol',1e-13,'MaxStep',.001), ...
    struct('RelTol',1e-12,'AbsTol',1e-14,'MaxStep',.0005)}}, ...
    'EnergyTolerance',1e-12,'EnergyPivotTolerance',1e-6, ...
    'DirectionalMatchTolerance',1e-2,'EventTimeTolerance',1e-8);
for key=fieldnames(options).'
    assert(isfield(o,key{1}),'PKBoundingSectorAudit:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
validateattributes(o.Steps,{'numeric'},{'vector','positive','finite','real'});
assert(numel(o.Steps)>=2&&all(diff(o.Steps)<0),'PKBoundingSectorAudit:Steps','Use at least two strictly decreasing steps.');
assert(isfield(report,'correction_return_policy')&&isa(report.correction_return_policy,'ReturnPolicyBase_v3'), ...
    'PKBoundingSectorAudit:Policy','Supply the actual corrected return-policy object.');
x0=orbit.initial_state(:);q=orbit.initial_mode;p=orbit.parameter;
s=QuadrupedSchema_v3.shared();targetEnergy=QuadrupedEnergy_v3.evaluate(x0,q,p);
assert(all(q==q(1))&&norm(x0(s.Leg.AngleIndices)-x0(s.Leg.AngleIndices(1)),inf)<1e-8, ...
    'PKBoundingSectorAudit:Parent','Expected all-four synchronized PK section data.');
V=zeros(14,4);V(5,1)=1;V(6,2)=1;
V(s.Leg.AngleIndices,3)=[.5;.5;-.5;-.5];V(s.Leg.RateIndices,4)=[.5;.5;-.5;-.5];
C=zeros(4,14);C(1,5)=1;C(2,6)=1;
C(3,s.Leg.AngleIndices)=[.5 .5 -.5 -.5];C(4,s.Leg.RateIndices)=[.5 .5 -.5 -.5];
np=numel(o.Profiles);nh=numel(o.Steps);results=cell(np,nh,4,2);bases=cell(np,1);interruption=[];
for profile=1:np
    try,check(context);catch err,interruption=failure(err);break;end
    settings=o.Profiles{profile};
    map=PoincareMap_v3(Quadrupedal_Dynamics_v3(),PoincareSection_v3.apex(4), ...
        HybridSimulator_v3(settings),report.correction_return_policy, ...
        struct('MaxReturnTime',30,'MaxSectionCrossings',64,'RunContext',context));
    problem=PeriodicOrbitResidual_v3(map,x0);
    family=EnergyFamilyResidual_v3(problem,x0,q,p,struct('Symmetry','left-right'));
    try
        [base,info]=map.evaluate(x0,q,p);bases{profile}=mapRecord(base,info,p,o);
        bases{profile}.full_closure=base-x0;bases{profile}.full_closure(1)=0;
    catch err
        bases{profile}=failure(err);
        if contains(err.identifier,'Deadline'),interruption=bases{profile};break;end
        continue
    end
    for hIndex=1:nh
        h=o.Steps(hIndex);
        for direction=1:4
            for side=1:2
                try,check(context);catch err,interruption=failure(err);break;end
                sign=2*side-3;item=struct('valid',false,'sign',sign, ...
                    'step',h,'direction',direction,'profile',profile,'settings',settings);
                try
                    trial=QuadrupedPhysicalChart_v3.retract(x0+sign*h*V(:,direction),q,p);
                    [trial,pivot]=energyLift(family,trial,q,p,targetEnergy,o);
                    item.energy_lift=pivot;item.trial_state=trial;
                    item.actual_sector_displacement=C*(trial-x0);
                    if norm(item.actual_sector_displacement)<h*1e-6
                        item.status='physical_direction_rank_loss';results{profile,hIndex,direction,side}=item;continue
                    end
                    [next,info]=map.evaluate(trial,q,p);item.return=mapRecord(next,info,p,o);
                    dp=(next-base)/(sign*h);dp(1)=0;
                    dr=((next-trial)-(base-x0))/(sign*h);dr(1)=0;
                    item.full13_directional_DP=dp(2:14);item.full13_directional_DR=dr(2:14);
                    item.projected4_directional_DP=C*dp;item.projected4_directional_DR=C*dr;
                    difference=next-base;difference(1)=0;item.zeroth_order_difference=norm(difference,inf);
                    item.valid=item.return.contact_viability.necessary_viability_passed&& ...
                        item.return.admissible&&isequal(info.final_mode,q);
                    item.status='finite_paired_directional_acquisition';
                    if ~item.valid,item.status='return_requires_physical_or_mode_audit';end
                catch err
                    item.status='failed_directional_map';item.failure=failure(err);
                    if contains(err.identifier,'Deadline'),interruption=item.failure;end
                end
                results{profile,hIndex,direction,side}=item;
                if ~isempty(interruption),break;end
            end
            if ~isempty(interruption),break;end
        end
        if ~isempty(interruption),break;end
    end
    if ~isempty(interruption),break;end
end
plusMinus=nan(np,nh,4);stepDifference=nan(np,max(0,nh-1),4,2);
profileDifference=nan(max(0,np-1),nh,4,2);zerothRatios=nan(np,max(0,nh-1),4,2);
matrix=nan(4);allFine=true;
for profile=1:np
 for hIndex=1:nh
  for direction=1:4
   a=results{profile,hIndex,direction,1};b=results{profile,hIndex,direction,2};
   if valid(a)&&valid(b),plusMinus(profile,hIndex,direction)=norm(a.projected4_directional_DP-b.projected4_directional_DP,inf);end
   for side=1:2
    a=results{profile,hIndex,direction,side};
    if hIndex>1
     b=results{profile,hIndex-1,direction,side};
     if valid(a)&&valid(b)
      stepDifference(profile,hIndex-1,direction,side)=norm(a.projected4_directional_DP-b.projected4_directional_DP,inf);
      zerothRatios(profile,hIndex-1,direction,side)=a.zeroth_order_difference/max(realmin,b.zeroth_order_difference);
     end
    end
    if profile>1
     b=results{profile-1,hIndex,direction,side};
     if valid(a)&&valid(b),profileDifference(profile-1,hIndex,direction,side)=norm(a.projected4_directional_DP-b.projected4_directional_DP,inf);end
    end
   end
  end
 end
end
for direction=1:4
 a=results{np,nh,direction,1};b=results{np,nh,direction,2};
 if valid(a)&&valid(b),matrix(:,direction)=(a.projected4_directional_DP+b.projected4_directional_DP)/2;else,allFine=false;end
end
errors=[plusMinus(:);stepDifference(:);profileDifference(:)];complete=all(isfinite(errors))&&allFine;
uncertainty=Inf;if complete,uncertainty=max(errors);end
matched=complete&&np>=2&&nh>=3&&uncertainty<=o.DirectionalMatchTolerance*max(1,norm(matrix,inf));
eigenvalues=[];if matched,eigenvalues=eig(matrix);end
audit=struct('schema','PK-paired-bounding-sector-directional-acquisition-v1','options',o, ...
    'source_state',x0,'mode',q,'parameter',p,'target_energy',targetEnergy, ...
    'direction_names',{{'pitch','pitch_rate','hind_minus_fore_angle','hind_minus_fore_rate'}}, ...
    'raw_directions',V,'sector_projection',C,'bases',{bases},'directional_results',{results}, ...
    'opposite_side_discrepancy',plusMinus,'step_discrepancy',stepDifference, ...
    'integration_profile_discrepancy',profileDifference,'zeroth_difference_ratios',zerothRatios, ...
    'all_comparisons_finite',complete,'empirical_projected_uncertainty',uncertainty, ...
    'resource_interrupted',~isempty(interruption),'interruption',interruption, ...
    'numerical_directional_match',matched,'projected4_candidate_matrix',matrix, ...
    'projected4_candidate_eigenvalues',eigenvalues, ...
    'common_C1_claimed',false,'C2_claimed',false,'Floquet_certificate',false,'attachment_claimed',false, ...
    'scope','Physical energy-leaf paired-direction acquisition only. Feasible event-order cones are recorded. Projection can omit parent coupling and need not be invariant; its candidate eigenvalues are not physical Floquet multipliers. Matching floating-point directional actions proves no common Frechet derivative or branching theorem.');
if ~isempty(context),audit.run_context=context.snapshot();end
end
function [x,audit]=energyLift(family,x,q,p,target,o)
u=family.packState(x);pivot=family.EnergyPivot;history=[];
for iteration=1:12
 x=family.fullState(u);value=QuadrupedEnergy_v3.evaluate(x,q,p)-target;history(end+1)=value; %#ok<AGROW>
 if abs(value)<=o.EnergyTolerance,audit=struct('pivot',pivot,'full_state_index',family.CoordinateIndices(pivot),'residuals',history,'iterations',iteration-1);return;end
 h=1e-6*max(1,abs(u(pivot)));a=u;b=u;a(pivot)=a(pivot)+h;b(pivot)=b(pivot)-h;
 derivative=(QuadrupedEnergy_v3.evaluate(family.fullState(a),q,p)-QuadrupedEnergy_v3.evaluate(family.fullState(b),q,p))/(2*h);
 assert(abs(derivative)>o.EnergyPivotTolerance,'PKBoundingSectorAudit:EnergyPivot','Regular fixed-energy pivot was lost.');
 u(pivot)=u(pivot)-value/derivative;
end
error('PKBoundingSectorAudit:EnergyLift','Fixed-energy pivot lift did not meet its registered tolerance.');
end
function out=mapRecord(next,info,p,o)
source=struct('trajectory',info.trajectory,'period',info.return_time,'parameter',p,'event_history',info.event_history);
data=HybridCycleData_v3.unpack(source);events=HybridCycleData_v3.physicalEvents(data);
orders=struct();paired=true;
for kind=["touchdown","liftoff"]
 times=cell(4,1);for k=1:numel(events),if events(k).kind==kind,times{events(k).leg_index}(end+1)=events(k).cycle_time;end,end
 counts=cellfun(@numel,times);n=min(counts);labels=strings(1,n);
 if numel(unique(counts))>1,paired=false;end
 for j=1:n
  hind=[times{1}(j),times{2}(j)];fore=[times{3}(j),times{4}(j)];
  paired=paired&&abs(diff(hind))<=o.EventTimeTolerance&&abs(diff(fore))<=o.EventTimeTolerance;
  delta=mean(fore)-mean(hind);
  if abs(delta)<=o.EventTimeTolerance,labels(j)="simultaneous_within_resolution";
  elseif delta<0,labels(j)="fore_pair_first";else,labels(j)="hind_pair_first";end
 end
 orders.(char(kind))=struct('leg_times',{times},'orders',labels,'counts',counts);
end
out=struct('next_state',next,'return_time',info.return_time,'event_history',info.event_history, ...
    'admissible',info.admissible,'final_mode',info.final_mode,'event_cones',orders, ...
    'bilateral_cohorts_preserved',paired,'contact_viability',ContactViabilityAudit_v3(source), ...
    'effective_event_word',info.section_relative_event_signature);
end
function tf=valid(item),tf=isstruct(item)&&isfield(item,'valid')&&item.valid;end
function check(context),if ~isempty(context),context.check();end,end
function out=failure(err),out=struct('valid',false,'identifier',err.identifier,'message',err.message);end
