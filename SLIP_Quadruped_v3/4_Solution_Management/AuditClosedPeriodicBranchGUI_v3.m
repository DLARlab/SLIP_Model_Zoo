function audit=AuditClosedPeriodicBranchGUI_v3(o)
% Read existing views and closed public branches; display saved data only.
% The exact byte candidate is a separate stage. This does not publish it,
% replay thin records, requalify points or certify whole raw runtime values.
methods=methodSources();r=V3Root_v3();
maps={identity(fullfile(r,'Audits_v3','Folder_Organization','locations.json'))};
if isequal(fieldnames(o),{'Action'})&&strcmp(o.Action,'methods')
 audit=struct('sources',{uniqueRefs([methods,maps])},'code_sources',{methods},'runtime_mapping_sources',{maps});return
end
required={'RunContext';'StageAudit';'StageClosed';'OutputFolder';'MaximumDecodedBytes';'MaximumOutputBytes';'SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required))&&o.MaximumDecodedBytes==1536*1024^2&& ...
 o.MaximumOutputBytes==8*1024^2&&~isfolder(o.OutputFolder));
c=o.RunContext;c.check();before=c.snapshot();
stage=one(o.StageAudit,'output',16*1024^2);owner=one(o.StageClosed,'closed',16*1024^2);
assert(strcmp(stage.schema,'closed-public-continuation-byte-candidate-v1')&&stage.passed&&~stage.published_to_P1&& ...
 goodZero(owner)&&bound(owner,o.StageAudit)&&same(owner.helper_source,stage.helper_source)&& ...
 strcmp(stage.run_context.identity,owner.run_context.identity)&&iscell(stage.current_views)&&numel(stage.current_views)==4&& ...
 iscell(stage.segments)&&numel(stage.segments)==2&&iscell(stage.source_displays)&&numel(stage.source_displays)==2);
assert(bound(owner,stage.catalog_candidate)&&bound(owner,stage.qualification_source)&& ...
 any(cellfun(@(v)same(v,stage.helper_source),stage.methods)));
old=cellfun(@(v)v.source,stage.current_views,'UniformOutput',false);
fresh=cellfun(@(v)v.dataset_stage,stage.segments,'UniformOutput',false);
raw=cellfun(@(v)v.primary_source,stage.source_displays,'UniformOutput',false);
inputs=uniqueRefs([{o.StageAudit,o.StageClosed,stage.current_catalog,stage.catalog_candidate,stage.qualification_source}, ...
 reshape(old,1,[]),reshape(fresh,1,[]),reshape(raw,1,[]),reshape(stage.source_manifest,1,[]),reshape(stage.methods,1,[]),methods,maps]);
assert(equal(inputs,uniqueRefs(o.SourceFiles)),'ClosedBranchGUI:Readset','Register the exact six datasets, displays, stage authorities, runtime map and current methods.');
guardAll(inputs,c);P=fullfile(r,'P1_Single_Flight_Phase_Continua');
oldCatalog=jsondecode(fileread(stage.current_catalog.path));oldCatalog.folder=P;
newFolder=fileparts(stage.segments{1}.dataset_stage.path);
newCatalog=jsondecode(fileread(stage.catalog_candidate.path));newCatalog.folder=newFolder;
% Published entries name their final physical files. The staged GUI must
% inspect the exact candidate bytes without changing the catalog artifact.
for k=1:numel(stage.segments)
 s=stage.segments{k};[entry,resolution]=ResolveNamedCatalog_v3(newCatalog,s.stable_id);assert(resolution.is_unique);
 at=find(strcmp({newCatalog.datasets.file},entry.file));assert(isscalar(at));newCatalog.datasets(at).file=s.dataset_stage.path;
end
oldController=QuadrupedGUIController_v3(r,P);newController=QuadrupedGUIController_v3(r,newFolder);
% Direct catalog resolution avoids enumerating unrelated MATs in P1.
allViews=cell(1,6);
for k=1:4
 q=stage.current_views{k};assert(strcmp(q.source.path,V3Path_v3(fullfile(P,q.file))));
 allViews{k}=struct('source',q.source,'stable_id',q.stable_id,'label',q.kind,'old',true,'segment_index',0);
end
for k=1:2
 q=stage.segments{k};assert(bound(owner,q.dataset_stage)&&strcmp(fileparts(q.dataset_stage.path),newFolder));
 allViews{4+k}=struct('source',q.dataset_stage,'stable_id',q.stable_id,'label',q.abbreviation,'old',false,'segment_index',k);
end
mkdir(o.OutputFolder);fig=figure('Visible','off','Color','w','Position',[40 40 1150 1150]);
figGuard=onCleanup(@()close(fig));tiles=tiledlayout(fig,3,2,'TileSpacing','compact','Padding','loose');
viewChecks=cell(6,1);images=cell(2,1);displayChecks=cell(2,1);schema=QuadrupedSchema_v3.shared();
for viewAt=1:6
 c.check();q=allViews{viewAt};verify(q.source);readHeaders=whos('-file',q.source.path);
 assert(sum([readHeaders.bytes])<=o.MaximumDecodedBytes,'ClosedBranchGUI:ReadAllocation','The WHOS estimate is a declared read gate, not reachable-object memory or peak RSS.');
 if q.old
  controller=oldController;catalog=oldCatalog;ix=EssentialBranchSolutionFile_v3.index(q.source.path);expectedIDs=ix.record_native_ids;
 else
  controller=newController;catalog=newCatalog;ix=BranchSolutionFile_v3.index(q.source.path);
  assert(strcmp(ix.storage_version,'BranchSolutionFile_v3:2'));
  segment=stage.segments{q.segment_index};assert(numel(ix.points)==segment.point_count&&numel(ix.edges)==segment.ordinary_edge_count);
  originals=BranchSolutionFile_v3.loadSolutions(q.source.path,(1:numel(ix.points)).');
  expectedIDs=cellfun(@OrbitContentIdentity_v3,originals,'UniformOutput',false);clear originals;
 end
 [resolved,resolution]=controller.loadCatalogEntry(catalog,q.stable_id);
 assert(resolution.is_unique&&isscalar(resolved)&&strcmp(controller.Datasets(resolved).source,q.source.path));
 entries=controller.Datasets(resolved).solutions;assert(numel(entries)==numel(ix.points)&&numel(expectedIDs)==numel(entries));
 lines=controller.lineSegments(resolved);drawn=zeros(0,2);
 for lineAt=1:numel(lines),run=lines(lineAt).record_indices(:);drawn=[drawn;run(1:end-1),run(2:end)];end %#ok<AGROW>
 declared=zeros(numel(ix.edges),2);for edgeAt=1:numel(ix.edges),declared(edgeAt,:)=[ix.edges{edgeAt}.from ix.edges{edgeAt}.to];end
 assert(isequal(sortrows(drawn),sortrows(declared)),'ClosedBranchGUI:Edges','Every drawn pair must be exactly an explicit source edge, including multiplicity.');
 speed=zeros(numel(entries),1);period=speed;
 for pointAt=1:numel(entries)
  c.check();controller.select(resolved,pointAt);record=controller.selected();
  assert(~record.accepted&&strcmp(OrbitContentIdentity_v3(record.orbit),expectedIDs{pointAt}));
  speed(pointAt)=record.initial_state(2);period(pointAt)=record.orbit.period;
 end
 ax=nexttile(tiles);hold(ax,'on');
 for lineAt=1:numel(lines),ids=lines(lineAt).record_indices;plot(ax,speed(ids),period(ids),'-','Color',[.65 .65 .65]);end
 scatter(ax,speed,period,16,'filled');xlabel(ax,'section v_x');ylabel(ax,'period');grid(ax,'on');
 title(ax,sprintf('%s: %d records, %d earned edges',q.label,numel(entries),size(drawn,1)),'Interpreter','none');
 viewChecks{viewAt}=struct('source',q.source,'stable_id',q.stable_id,'point_count',numel(entries), ...
  'ordinary_edge_count',numel(ix.edges),'polyline_count',numel(lines),'drawn_pairs',drawn, ...
  'all_drawn_pairs_equal_explicit_source_edges',true,'all_saved_native_ids_match_GUI_selected_records',true,'catalog_resolves_exact_source',true);
 if ~q.old
  segmentAt=q.segment_index;request=stage.source_displays{segmentAt};
  records=stage.segments{segmentAt}.records;assert(iscell(records)&&iscolumn(records)&&numel(records)==numel(ix.points));
  qualified=false(numel(records),1);
  for recordAt=1:numel(records)
   item=records{recordAt};assert(strcmp(builtin('class',item),'struct')&&isscalar(item)&& ...
    strcmp(builtin('class',item.native_id),'char')&&isrow(item.native_id)&&strcmp(item.native_id,expectedIDs{recordAt})&& ...
    strcmp(builtin('class',item.additional_qualified),'logical')&&isscalar(item.additional_qualified)&& ...
    strcmp(builtin('class',item.fine_passed),'logical')&&isequal(size(item.fine_passed),[1 2]));
   qualified(recordAt)=item.additional_qualified&&all(item.fine_passed);
  end
  lastQualified=find(qualified,1,'last');
  assert(~isempty(lastQualified)&&request.segment_index==segmentAt&& ...
   strcmp(builtin('class',request.point_index),'double')&&isscalar(request.point_index)&& ...
   isfinite(request.point_index)&&request.point_index==fix(request.point_index)&&request.point_index>=1&& ...
   request.point_index<=numel(ix.points)&&request.point_index==lastQualified&&request.require_bilateral&& ...
   strcmp(request.native_id,records{request.point_index}.native_id)&&strcmp(request.native_id,expectedIDs{request.point_index}));
  viewChecks{viewAt}.literal_additional_qualified_and_fine_pair_mask=qualified;
  viewChecks{viewAt}.final_indexed_frontier_retained_without_qualification_upgrade=~qualified(end);
  [orbit,report,loadMessages]=savedDisplay(request.primary_source,o.MaximumDecodedBytes);
  assert(isempty(loadMessages)&&strcmp(OrbitContentIdentity_v3(orbit),request.native_id)&&nine(report));
  controller.select(resolved,request.point_index);record=controller.selected();
  assert(equal(record.initial_state,orbit.initial_state)&&equal(record.initial_mode,orbit.initial_mode)&& ...
   equal(record.parameter,orbit.parameter)&&equal(record.orbit.period,orbit.period));
  assert(strcmp(builtin('class',orbit.trajectory),'Trajectory_v3')&&isscalar(orbit.trajectory));
  trajectory=orbit.trajectory;t=trajectory.time;
  assert(numel(t)>1&&abs(t(1))<=1e-10&&all(diff(t)>=0)&&abs((t(end)-t(1))-orbit.period)<=1e-9&& ...
   size(trajectory.state,2)==14&&all(isfinite(trajectory.state),'all'),'ClosedBranchGUI:SavedTrajectory','Require a complete saved trajectory; no replay is substituted.');
  record.orbit=orbit;frames=controller.frames(1,true,record);
  angles=frames.state(:,schema.Leg.AngleIndices);rates=frames.state(:,schema.Leg.RateIndices);
  eligible=find(frames.mode(:,1)==frames.mode(:,2)&frames.mode(:,3)==frames.mode(:,4)& ...
   max(abs([angles(:,1)-angles(:,2),angles(:,3)-angles(:,4),rates(:,1)-rates(:,2),rates(:,3)-rates(:,4)]),[],2)<=1e-8);
  assert(~isempty(eligible));picks=zeros(1,3);fractions=[0 .25 .5];
  for frameAt=1:3,[~,hit]=min(abs(frames.time(eligible)-fractions(frameAt)*orbit.period));picks(frameAt)=eligible(hit);end
  assert(numel(unique(picks))==3);
  picture=figure('Visible','off','Color','w','Position',[60 60 1200 430]);pictureGuard=onCleanup(@()close(picture));
  frameTiles=tiledlayout(picture,1,3,'TileSpacing','compact','Padding','loose');frameTiles.OuterPosition=[0 0 1 .86];
  for frameAt=1:3
   sample=picks(frameAt);frameAxis=nexttile(frameTiles);
   animation=SLIP_Animation_Quad_v3(orbit,[],frameAxis,struct('Visible','off','AnimationMode','Simple','SlowDown',0));
   animation.update(frames.time(sample),frames.state(sample,:).',frames.mode(sample,:).',false);
   title(frameAxis,sprintf('t/T=%.4f',frames.time(sample)/orbit.period));
  end
  annotation(picture,'textbox',[.02 .9 .96 .08],'String',sprintf('%s / final qualified point %d: actual saved source',q.label,request.point_index), ...
   'EdgeColor','none','HorizontalAlignment','center');
  imageFile=fullfile(o.OutputFolder,sprintf('segment_%02d_saved_frames.png',segmentAt));assert(~isfile(imageFile));exportgraphics(picture,imageFile);clear pictureGuard;
  images{segmentAt}=identity(imageFile);displayChecks{segmentAt}=struct('segment_index',segmentAt,'point_index',request.point_index, ...
   'source',request.primary_source,'native_id',request.native_id,'saved_source_only',true,'frame_count',3, ...
   'selected_times',frames.time(picks),'selected_states',frames.state(picks,:),'selected_modes',frames.mode(picks,:), ...
   'bilateral_filter_requested',true,'bilateral_state_tolerance',1e-8,'literal_enabled_load_messages',loadMessages);
  clear orbit report trajectory frames record;
 end
 enforceCap(o.OutputFolder,o.MaximumOutputBytes);
end
graphFile=fullfile(o.OutputFolder,'closed_public_branches_GUI_graphs.png');title(tiles,'Existing views and separately closed public continuation branches','Interpreter','none');
exportgraphics(fig,graphFile);clear figGuard;guardAll(inputs,c);after=c.snapshot();
assert(after.map_attempts==before.map_attempts&&after.map_unfinished==0);
audit=struct('schema','closed-public-branch-six-view-GUI-and-saved-source-display-audit-v1','passed',true, ...
 'stage_audit_source',o.StageAudit,'stage_closed_source',o.StageClosed,'views',{viewChecks},'animation_images',{images}, ...
 'graph_image',identity(graphFile),'actual_saved_sources',{displayChecks},'animation_frame_count',6, ...
 'direct_catalog_resolution_only_no_unregistered_folder_enumeration',true,'manual_visual_QA_pending',true, ...
 'source_whole_runtime_or_new_scientific_coverage_claimed',false,'thin_orbits_replayed',false, ...
 'source_interface_scope','Saved GUI/classification/geometry/resampling interfaces are uninstrumented; no zero-model-point claim. No propagation requested.', ...
 'methods',{methods},'runtime_mapping_sources',{maps},'source_files',{inputs},'new_maps',0,'new_ODE',0,'new_admissions',0,'run_context',after);
file=fullfile(o.OutputFolder,'audit.mat');save(file,'audit','-v7');for pass=1:2,z=load(file,'audit');assert(equal(z.audit,audit));end
enforceCap(o.OutputFolder,o.MaximumOutputBytes);guardAll(inputs,c);
fprintf('CLOSED_PUBLIC_BRANCH_GUI_GREEN graphs6 savedFrames6 maps0 visualPending1 P1writes0\n');
end
function [orbit,report,messages]=savedDisplay(ref,cap)
verify(ref);h=whos('-file',ref.path);assert(isscalar(h)&&strcmp(h.name,'returned')&&strcmp(h.class,'struct')&&isequal(h.size,[1 1])&&h.bytes<=cap);
settings=warning('query','all');[oldMessage,oldID]=lastwarn;cleanup=onCleanup(@()restoreWarnings(settings,oldMessage,oldID));
warning('on','all');lastwarn('');loaded=[];messages=evalc('loaded=load(ref.path,''returned'');');clear cleanup;
v=loaded.returned;assert(strcmp(builtin('class',v),'struct')&&isscalar(v)&& ...
 isequal(sort(fieldnames(v)),sort({'orbit';'report';'owner_after_return';'service_transaction';'compaction_or_extra_qualification_performed'}))&& ...
 strcmp(builtin('class',v.orbit),'HybridOrbit_v3')&&isscalar(v.orbit)&&strcmp(builtin('class',v.report),'struct')&&isscalar(v.report)&& ...
 isequal(v.compaction_or_extra_qualification_performed,false),'ClosedBranchGUI:SavedEnvelope','Only the exact pre-compaction five-field saved return is supported.');
orbit=v.orbit;report=v.report;verify(ref);
end
function restoreWarnings(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function value=one(ref,name,cap),verify(ref);h=whos('-file',ref.path);at=find(strcmp({h.name},name));assert(isscalar(at)&&strcmp(h(at).class,'struct')&&isequal(h(at).size,[1 1])&&h(at).bytes<=cap);z=load(ref.path,name);value=z.(name);verify(ref);end
function enforceCap(folder,cap),d=dir(fullfile(folder,'**','*'));d=d(~[d.isdir]);assert(sum([d.bytes])+256*1024<=cap,'ClosedBranchGUI:OutputCap','Preserve complete partial displays; no automatic allocation increase.');end
function yes=nine(v),keys={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'};yes=isfield(v,'accepted')&&isequal(v.accepted,true)&&isfield(v,'acceptance_gates')&&isequal(sort(fieldnames(v.acceptance_gates)),sort(keys(:)))&&all(cellfun(@(k)isequal(v.acceptance_gates.(k),true),keys));end
function yes=goodZero(v),yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&&v.run_context.map_attempts==0&&v.run_context.map_completed==0&&v.run_context.map_unfinished==0;end
function yes=bound(v,s),yes=any(cellfun(@(q)same(q,s),v.result_sources));end
function yes=same(a,b),yes=strcmp(a.path,b.path)&&strcmp(a.sha256,b.sha256)&&a.bytes==b.bytes;end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function v=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(isequal(identity(v.path),v),'ClosedBranchGUI:Changed','An exact source or method changed.');end
function guardAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(order);out={};for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(isequal(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end;end
function methods=methodSources()
names={mfilename,'V3Root_v3','V3Path_v3','QuadrupedGUIController_v3','EssentialBranchSolutionFile_v3','BranchSolutionFile_v3', ...
 'ResolveNamedCatalog_v3','CatalogPhysicalParameter_v3','ResampleHybridTrajectory_v3','SLIP_Animation_Quad_v3', ...
 'OrbitContentIdentity_v3','QuadrupedSchema_v3','C1ScientificDigest_v3','RoundSHA256_v3','GraphicsDataAdapter_v3', ...
 'GaitSemanticTable_v3','GaitIdentification_v3','ComputeJointLegGeometry_v3','HybridCycleData_v3', ...
 'TouchdownDiagnostics_v3','PrimitiveCycleCheck_v3','EventCluster_v3','CircularPhase_v3','FlightApexObservable_v3', ...
 'HybridOrbit_v3','Trajectory_v3','RecordedReturnPolicy_v3'};
methods=cellfun(@(n)identity(which(n)),names,'UniformOutput',false);
end
