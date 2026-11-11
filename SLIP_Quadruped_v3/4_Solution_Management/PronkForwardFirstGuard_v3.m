function result=PronkForwardFirstGuard_v3(orbit,circular,ctx)
%PRONKFORWARDFIRSTGUARD_V3 Saved exact-pronk formula vs actual first TD.
% Empirical stationary partitions expose an earlier pocket even when the
% finite-step returned trajectory contains only the later contact word.
ctx.check();assert(circular.source_exact_pronk_verified);d=HybridCycleData_v3.unpack(orbit);x=d.state(1,:).';h=d.history;
assert(isequal(d.parameter(:),[10;10;20;20;1;1;0;0;2;.5]) ...
 &&isequal(x,circular.source_initial_state)&&d.period==circular.period, ...
 'PronkFirstGuard:Source','Require the same exact principal-pronk circular-audit source.');
isTD=arrayfun(@(e)~e.is_stop&&isfield(e.metadata,'event_kind')&&strcmp(e.metadata.event_kind,'touchdown'),h);
td=h(isTD);assert(~isempty(td));actual=td(1).time-d.start_time;assert(actual>0);
counter=containers.Map({'points'},{0});profiles=cell(1,3);steps=[.0005 .00025 .000125];
for k=1:3
 ctx.check();grid=linspace(0,actual,ceil(actual/steps(k))+1);[~,slope]=model(grid,x,ctx,counter);stationary=[];
 hits=find(slope(1:end-1).*slope(2:end)<0);
 for j=hits,stationary(end+1)=fzero(@(t)derivative(t,x,ctx,counter),grid([j j+1]),optimset('TolX',1e-13,'Display','off'));end %#ok<AGROW>
 stationary=[stationary,grid(slope==0)];stationary=unique(stationary(stationary>1e-10&stationary<actual-1e-10));
 partition=unique(sort([0 stationary actual]));values=model(partition,x,ctx,counter);roots=[];
 for j=1:numel(partition)-1
  if values(j)>0&&values(j+1)<0
   roots(end+1)=fzero(@(t)model(t,x,ctx,counter),partition([j j+1]),optimset('TolX',1e-13,'Display','off')); %#ok<AGROW>
  end
 end
 [endValue,endSlope]=model(actual,x,ctx,counter);
 if abs(endValue)<=max(1e-8,100*circular.empirical_model_guard_uncertainty)&&endSlope<0,roots(end+1)=actual;end
 first=Inf;if ~isempty(roots),first=min(roots);end
 profiles{k}=struct('grid_step',steps(k),'stationary_points',stationary,'partition',partition,'partition_guard_values',values, ...
  'incoming_roots',roots,'first_incoming_root',first,'actual_first_TD_model_guard',endValue,'actual_first_TD_model_slope',endSlope);
end
first=profiles{3}.first_incoming_root;rootSpread=max(abs(cellfun(@(row)row.first_incoming_root,profiles)-first));
actualIDs=[td(abs([td.time]-td(1).time)<1e-8).guard_id];
result=struct('schema','saved-pronk-forward-first-eligible-guard-partition-v1','actual_first_TD_time',actual,'actual_first_TD_guard_ids',actualIDs, ...
 'ideal_synchronized_first_guard_ids',[1 3 5 7],'profiles',{profiles},'first_incoming_algebraic_root',first,'root_coarsening_variation',rootSpread, ...
 'first_guard_matches_production_word',isfinite(first)&&abs(first-actual)<=1e-8&&rootSpread<=1e-8&&isequal(sort(actualIDs),[1 3 5 7]), ...
 'earlier_algebraic_root_observed',isfinite(first)&&first<actual-1e-8,'continuous_minimum',circular.minimum_proper_stationary_guard, ...
 'continuous_minimum_empirical_uncertainty',circular.empirical_model_guard_uncertainty, ...
 'circular_feature_qualification',circular.qualified,'analytic_guard_formula_points',counter('points'),'new_maps',0,'new_ODE_calls',0, ...
 'validated_all_roots_certificate',false,'scope','Empirical stationary partitions in the saved exact-pronk initial flight; no native event is suppressed or installed.');
end
function [g,gd]=model(t,x,ctx,counter)
ctx.check();counter('points')=counter('points')+numel(t);omega=sqrt(20);a=x(7)*cos(omega*t)+x(8)/omega*sin(omega*t);v=-omega*x(7)*sin(omega*t)+x(8)*cos(omega*t);
g=x(3)-t.^2/2-cos(a);gd=-t+sin(a).*v;
end
function gd=derivative(t,x,ctx,counter),[~,gd]=model(t,x,ctx,counter);end
