function publication=ExportAdmittedOrbitView_v3(manifest,outputFolder,options)
%EXPORTADMITTEDORBITVIEW_V3 Immutable saved-only GUI view of qualified sources.
% A manifest names hash-bound original orbit/report/fine receipts and a
% separate qualification receipt. No simulation or new admission is allowed.
% Point labels remain point labels; this exporter establishes no branch name,
% edge, component, attachment theorem, or coverage interval.
if nargin<3,options=struct();end
o=struct('RunContext',[],'RenderAnimation',true);
for key=fieldnames(options).',assert(isfield(o,key{1}));o.(key{1})=options.(key{1});end
ctx=o.RunContext;assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();before=ctx.snapshot();
root=V3Root_v3(mfilename('fullpath'));outputFolder=canonical(outputFolder);
assert(startsWith(outputFolder,[canonical(root),filesep]),'AdmittedView:Scope','Write only under v3.');
assert(~isfolder(outputFolder),'AdmittedView:Immutable','Use a new immutable snapshot folder.');
assert(isstruct(manifest)&&isscalar(manifest)&&strcmp(manifest.schema,'admitted-orbit-view-input-v1'));
assert(iscell(manifest.points)&&~isempty(manifest.points)&&numel(manifest.physical_parameter)==10);
verify(manifest.evidence_source);mkdir(outputFolder);
solutions=cell(size(manifest.points));samples=cell(size(solutions));records=struct([]);
for k=1:numel(manifest.points)
 ctx.check();descriptor=manifest.points{k};verify(descriptor.source);verify(descriptor.qualification_source);
 proof=readValue(descriptor.qualification_source.path,descriptor.qualification_locator);
 assert(proof.admitted9_fine2&&proof.producer_qualified&&proof.source_epoch_unchanged, ...
  'AdmittedView:Qualification','An original source qualification is required.');
 assert(strcmp(proof.source.sha256,descriptor.source.sha256)&&strcmp(canonical(proof.source.path),canonical(descriptor.source.path)));
 orbit=readValue(descriptor.source.path,field(descriptor.source,'orbit_locator','orbit'));
 report=readValue(descriptor.source.path,field(descriptor.source,'report_locator','report'));
 fine=readValue(descriptor.source.path,field(descriptor.source,'fine_locator','fine'));
 assert(isa(orbit,'HybridOrbit_v3')&&isscalar(orbit)&&isequal(orbit.parameter(:),manifest.physical_parameter(:)));
 assertNine(report);assertFine(fine);assertSavedSpan(orbit);
 assert(isequal(orbit.initial_state(:),proof.state14(:))&&isequal(orbit.initial_mode(:),proof.mode4(:)) ...
  &&isequal(orbit.parameter(:),proof.parameter10(:))&&orbit.period==proof.period);
 [~,policy]=RecordedReturnPolicy_v3(report);assert(policy.complete);
 memory=report.execution_memory_closure;
 assert(memory.initial.canonical_enabled_flags_determined&&memory.returned.canonical_enabled_flags_determined ...
  &&isequal(memory.initial.canonical_enabled_armed_flags,memory.returned.canonical_enabled_armed_flags));
 assert(report.contact_viability.necessary_viability_passed);
 speed=OrbitSpeed_v3(orbit);[v,phase]=FlightApexObservable_v3(orbit);g=report.classification;
 receipt=compactReceipt(report,descriptor.source);
 solutions{k}=struct('orbit',orbit,'classification',g,'validation',receipt,'accepted',false, ...
  'status','saved qualified evidence; fresh shared admission required for new operations', ...
  'provenance',descriptor);
 sample=struct('id',descriptor.id,'source',descriptor.source,'qualification_source',descriptor.qualification_source, ...
  'qualification_locator',descriptor.qualification_locator,'native_record_id',OrbitContentIdentity_v3(orbit), ...
  'point_label',char(g.canonical_point_label),'native_gait',char(g.validated_gait_type), ...
  'measured_primitive_flight_count',g.primitive_flight_count,'per_flight_postures',g.all_per_flight_postures, ...
  'energy',QuadrupedEnergy_v3.evaluate(orbit.initial_state,orbit.initial_mode,orbit.parameter), ...
  'signed_amplitude',mean(orbit.initial_state([7 9]))-mean(orbit.initial_state([11 13])), ...
  'flight_apex_velocity',v,'flight_apex_phase',phase,'signed_mean_velocity',speed.mean_signed_velocity, ...
  'horizontal_displacement',speed.horizontal_displacement,'primitive_period',orbit.period, ...
  'full_closure',report.full_closure,'fine_full_norms',cellfun(@(f)norm(f.full_residual,inf),fine), ...
  'admitted9_fine2',true,'new_admission',false,'source_epoch_unchanged',true, ...
  'historical_family_correspondence','unresolved','canonical_branch_name_established',false);
 samples{k}=sample;
 record=struct('solution_index',k,'source_id',descriptor.id,'classification_label',sample.point_label, ...
  'physical_flight_count',sample.measured_primitive_flight_count,'period',orbit.period, ...
  'signed_drift',speed.horizontal_displacement,'physical_component_id','unresolved globally');
 if isempty(records),records=record;else,records(k)=record;end
 verify(descriptor.source);verify(descriptor.qualification_source);
end
% This generic snapshot is a scatter view. Qualified numerical edges stay in
% their original typed graph until an explicit graph-aware publication owns
% their rendering. A sequence in a manifest is never promoted to adjacency.
components=struct('component_identity',{},'record_indices',{},'ordered',{},'scope',{});
for k=1:numel(samples)
 components(k)=struct('component_identity',samples{k}.id,'record_indices',k,'ordered',false, ...
  'scope','Independent saved record; no display adjacency inferred.');
end
branch=struct('schema_version','named-continua-GUI-v3-2','records',records,'components',components, ...
 'curve_scope','Saved qualified point diagnostics; original typed edge evidence remains external.');
summary=struct('schema','admitted-orbit-saved-view-v1','created_utc',utc(), ...
 'physical_parameter',manifest.physical_parameter,'evidence_source',manifest.evidence_source, ...
 'record_count',numel(samples),'new_admissions_performed',0,'new_integrations_performed',0, ...
 'canonical_branch_name_established',false,'scientific_target_completed',false,'scope',manifest.scope);
datasetFile=fullfile(outputFolder,'Qualified_Orbit_Diagnostics_v3.mat');
save(datasetFile,'solutions','branch','summary','-v7.3');
query='QualifiedOrbitSnapshot';entry=struct('file','Qualified_Orbit_Diagnostics_v3.mat', ...
 'stable_dataset_id',query,'dataset_key',query,'abbreviation','diagnostic', ...
 'display_name','Qualified saved orbit diagnostics','solution_count',numel(samples), ...
 'component_count',numel(components),'physical_parameter',manifest.physical_parameter, ...
 'dataset_sha256',RoundSHA256_v3(datasetFile),'canonical_branch_name_established',false);
catalog=struct('schema_version','named-continua-catalog-v3-2','created_utc',utc(), ...
 'folder',outputFolder,'scope',manifest.scope,'datasets',entry);
writeJSON(fullfile(outputFolder,'Branch_Catalog_v3.json'),catalog);
gui=guiCheck(root,outputFolder,datasetFile,query,solutions,samples,o.RenderAnimation,ctx);
verify(manifest.evidence_source);after=ctx.snapshot();
assert(after.map_attempts==before.map_attempts,'AdmittedView:NoMaps','A saved-only view must not execute physical maps.');
publication=struct('schema','admitted-orbit-view-publication-v1','created_utc',utc(), ...
 'manifest',manifest,'samples',{samples},'catalog',catalog,'gui_checks',gui, ...
 'dataset_source',identity(datasetFile),'helper_source',identity([mfilename('fullpath'),'.m']), ...
 'actual_new_Poincare_entries',0,'actual_new_ODE_segments',0,'run_context',after, ...
 'scientific_target_completed',false,'scope',manifest.scope);
save(fullfile(outputFolder,'publication.mat'),'publication','-v7.3');
writeJSON(fullfile(outputFolder,'publication.json'),publication);
fprintf('ADMITTED_VIEW_CLOSED records%d frames%d maps0\n',numel(samples),gui.rendered_frame_count);
end
function result=guiCheck(root,folder,file,query,solutions,samples,render,ctx)
controller=QuadrupedGUIController_v3(root,folder);files=controller.setFolder(folder);
[~,name,ext]=fileparts(file);assert(ismember([name,ext],files));index=controller.loadDataset(file);
[indices,resolution]=controller.loadCatalogEntry(fullfile(folder,'Branch_Catalog_v3.json'),query);
assert(isequal(indices,index)&&resolution.is_unique&&isempty(controller.lineSegments(index)));
assert(all(isfinite(controller.gaitColors(index)),'all'));
checks=cell(size(samples));rendered=0;images=fullfile(folder,'AnimationChecks');if render,mkdir(images);end
for k=1:numel(samples)
 ctx.check();controller.select(index,k);record=controller.selected();orbit=solutions{k}.orbit;
 assert(~record.accepted&&isequal(record.initial_state,orbit.initial_state)&&isequal(record.initial_mode,orbit.initial_mode) ...
  &&isequal(record.parameter,orbit.parameter)&&strcmp(OrbitContentIdentity_v3(record.orbit),samples{k}.native_record_id));
 assert(strcmp(char(record.classification.canonical_point_label),samples{k}.point_label));
 assertSavedSpan(record.orbit);frames=controller.frames(1,true,record);picks=unique(round(linspace(1,numel(frames.time),3)));assert(numel(picks)==3);
 png='';if render
  fig=figure('Visible','off','Color','w','Position',[50 50 1200 420]);cleanup=onCleanup(@()close(fig));
  layout=tiledlayout(fig,1,3,'TileSpacing','compact','Padding','loose');layout.OuterPosition=[0 0 1 .86];
  for j=1:3
   ax=nexttile(layout);animation=SLIP_Animation_Quad_v3(record.orbit,[],ax,struct('Visible','off','AnimationMode','Simple','SlowDown',0));
   row=picks(j);animation.update(frames.time(row),frames.state(row,:).',frames.mode(row,:).',false);
   title(ax,sprintf('t/T = %.4f',frames.time(row)/orbit.period));
  end
  annotation(fig,'textbox',[.02 .90 .96 .08],'String',samples{k}.id,'Interpreter','none', ...
   'EdgeColor','none','HorizontalAlignment','center','VerticalAlignment','middle','FontSize',12,'FitBoxToText','off');
  png=fullfile(images,sprintf('point_%03d.png',k));exportgraphics(fig,png);clear cleanup;rendered=rendered+3;
 end
 checks{k}=struct('id',samples{k}.id,'exact_saved_state_loaded',true,'import_acceptance_false',true, ...
  'point_classification_preserved',true,'frame_count',numel(frames.time),'three_frame_indices',picks,'image',png);
end
result=struct('passed',true,'folder_discovery',true,'catalog_selection',true, ...
 'all_records_checked',true,'declared_scatter_preserved',true,'new_integrations',0, ...
 'rendered_frame_count',rendered,'points',{checks});
end
function assertNine(r)
keys={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations', ...
 'family_constraint','physical_inequalities','primitive_identity','replay_determinism'};
assert(isstruct(r)&&r.accepted&&numel(fieldnames(r.acceptance_gates))==9 ...
 &&all(isfield(r.acceptance_gates,keys))&&all(structfun(@(v)isequal(v,true),r.acceptance_gates)) ...
 &&strcmp(r.primitive.status,'primitive_within_checked_bound')&&r.primitive.cover_count==1,'AdmittedView:NineGates','Original nine gates required.');
end
function assertFine(fine)
assert(iscell(fine)&&numel(fine)==2&&isequal(sort(cellfun(@(f)f.MaxStep,fine(:))),[.00025;.0005]));
for k=1:2
 f=fine{k};
 % Both producers store the absolute max |H-H(1)| over every saved row.
 % Their literal field names differ; no missing energy value is defaulted.
 if isfield(f,'energy_variation'),variation=f.energy_variation;
 else,assert(isfield(f,'sampled_energy_variation'));variation=f.sampled_energy_variation;end
 assert(f.passed&&f.mode_closed&&norm(f.full_residual,inf)<=1e-8&&variation<=1e-8, ...
  'AdmittedView:Fine','Both original plain fine replays required.');
end
end
function assertSavedSpan(orbit)
t=orbit.trajectory;assert(isa(t,'Trajectory_v3'));time=t.time(:);
assert(numel(time)>=2&&size(t.state,1)==numel(time)&&size(t.state,2)==14&&all(isfinite(time)) ...
 &&all(isfinite(t.state),'all')&&all(diff(time)>=0)&&abs((time(end)-time(1))-orbit.period)<=max(1e-9,1e-7*orbit.period), ...
 'AdmittedView:Trajectory','Require the complete saved native span; no GUI integration fallback.');
end
function out=compactReceipt(r,source)
keys={'accepted','acceptance_gates','classification','primitive','full_closure','full_closure_residual', ...
 'correction_return_policy','correction_return_policy_evidence','physical_inequalities','contact_viability', ...
 'execution_memory_closure','family_conditions','constraint_residual','final_scaled_norm','event_signature'};
out=struct('source_full_report',source,'new_admission',false);
for k=1:numel(keys),if isfield(r,keys{k}),out.(keys{k})=r.(keys{k});end,end
end
function value=readValue(file,locator)
tokens=strsplit(char(locator),'.');root=regexp(tokens{1},'^[A-Za-z]\w*','match','once');assert(~isempty(root));value=load(file,root);
for k=1:numel(tokens)
 segment=tokens{k};name=regexp(segment,'^[A-Za-z]\w*','match','once');assert(~isempty(name));value=value.(name);tail=segment(numel(name)+1:end);
 if isempty(tail),continue;end
 assert((tail(1)=='('&&tail(end)==')')||(tail(1)=='{'&&tail(end)=='}'));digits=tail(2:end-1);assert(~isempty(digits)&&all(isstrprop(digits,'digit')));index=str2double(digits);assert(index>=1&&index==fix(index));
 if tail(1)=='{',value=value{index};else,value=value(index);end
end
end
function verify(source),assert(strcmp(source.sha256,RoundSHA256_v3(source.path)),'AdmittedView:SourceSHA','Source changed: %s',source.path);end
function id=identity(file),d=dir(file);id=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function out=field(s,key,fallback),out=fallback;if isfield(s,key),out=s.(key);end,end
function out=canonical(file),out=char(java.io.File(char(file)).getCanonicalPath());end
function out=utc(),out=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));end
function writeJSON(file,value),fid=fopen(file,'w');assert(fid>=0);cleanup=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',jsonencode(value,PrettyPrint=true));end
