function audit=AuditEssentialBranchCandidateGUI_v3(o)
% Saved GUI/catalog reads and source-trajectory displays of a staged graph.
% A thin native record never requests propagation or a new qualification.
c=o.RunContext;c.check();r=V3Root_v3();before=c.snapshot();
required={'RunContext','StageAudit','StageClosed','SourceDisplays','OutputFolder','Title','MaximumDecodedBytes','MaximumOutputBytes','SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required(:)))&&~isfolder(o.OutputFolder)&& ...
 o.MaximumDecodedBytes>0&&o.MaximumOutputBytes>0&&~isempty(o.SourceDisplays));
verify(o.StageAudit);verify(o.StageClosed);z=load(o.StageAudit.path,'output');stage=z.output;
z=load(o.StageClosed.path,'closed');closed=z.closed;
assert(stage.passed&&~stage.published_to_P1&&goodZero(closed)&&bound(closed,o.StageAudit)&& ...
 strcmp(stage.run_context.identity,closed.run_context.identity)&&numel(stage.views)>=1);
verify(stage.qualification_source);verify(stage.catalog_candidate);
assert(bound(closed,stage.qualification_source)&&bound(closed,stage.catalog_candidate));
names={mfilename,'V3Root_v3','QuadrupedGUIController_v3','EssentialBranchSolutionFile_v3', ...
 'ResolveNamedCatalog_v3','ResampleHybridTrajectory_v3','SLIP_Animation_Quad_v3', ...
 'OrbitContentIdentity_v3','QuadrupedSchema_v3','C1ScientificDigest_v3','RoundSHA256_v3', ...
 'CatalogPhysicalParameter_v3','GraphicsDataAdapter_v3','GaitSemanticTable_v3','GaitIdentification_v3', ...
 'ComputeJointLegGeometry_v3','BranchSolutionFile_v3','HybridCycleData_v3','TouchdownDiagnostics_v3', ...
 'PrimitiveCycleCheck_v3','EventCluster_v3','CircularPhase_v3','FlightApexObservable_v3'};
methods=cellfun(@(n)id(which(n)),names,'UniformOutput',false);
datasets=cellfun(@(v)v.dataset_stage,stage.views,'UniformOutput',false);
primaries=cellfun(@(v)v.primary_source,o.SourceDisplays,'UniformOutput',false);
inputs=uniqueRefs([{o.StageAudit,o.StageClosed,stage.qualification_source,stage.catalog_candidate}, ...
 reshape(datasets,1,[]),reshape(primaries,1,[]),reshape(stage.source_manifest,1,[]),reshape(stage.methods,1,[]),methods]);
assert(equal(uniqueRefs(o.SourceFiles),inputs),'BranchGUI:Readset','Register every exact dataset, saved source, authority and method before GUI reads.');
for k=1:numel(inputs),c.check();verify(inputs{k});end
folder=fileparts(stage.views{1}.dataset_stage.path);controller=QuadrupedGUIController_v3(r,folder);
listed=controller.setFolder(folder);catalog=jsondecode(fileread(stage.catalog_candidate.path));catalog.folder=folder;
% Stage inspection reads candidate files, while the unchanged catalog bytes
% continue to describe their final physical publication locations.
for k=1:numel(stage.views)
 view=stage.views{k};[entry,resolution]=ResolveNamedCatalog_v3(catalog,['P1PartialNative' view.kind]);assert(resolution.is_unique);
 at=find(strcmp({catalog.datasets.file},entry.file));assert(isscalar(at));catalog.datasets(at).file=view.dataset_stage.path;
end
master=EssentialBranchSolutionFile_v3.index(stage.views{1}.dataset_stage.path);
mkdir(o.OutputFolder);fig=figure('Visible','off','Color','w','Position',[40 40 1150 850]);
closer=onCleanup(@()close(fig));layout=tiledlayout(fig,ceil(numel(stage.views)/2),2,'TileSpacing','compact','Padding','loose');
views=cell(numel(stage.views),1);images={};displays={};schema=QuadrupedSchema_v3.shared();
for v=1:numel(stage.views)
 c.check();view=stage.views{v};verify(view.dataset_stage);assert(bound(closed,view.dataset_stage));
 [resolved,resolution]=controller.loadCatalogEntry(catalog,['P1PartialNative' view.kind]);
 assert(resolution.is_unique&&isscalar(resolved)&&strcmp(controller.Datasets(resolved).source,view.dataset_stage.path));
 entries=controller.Datasets(resolved).solutions;assert(numel(entries)==numel(view.master_indices));
 segments=controller.lineSegments(resolved);viewIndex=EssentialBranchSolutionFile_v3.index(view.dataset_stage.path);
 drawn=zeros(0,2);
 for j=1:numel(segments)
  run=segments(j).record_indices(:);drawn=[drawn;run(1:end-1),run(2:end)]; %#ok<AGROW>
 end
 declared=zeros(0,2);
 for j=1:numel(viewIndex.edges),edge=viewIndex.edges{j};declared(end+1,:)=[edge.from edge.to];end %#ok<AGROW>
 assert(size(drawn,1)==view.ordinary_edge_count&&isequal(sortrows(drawn),sortrows(declared)), ...
  'BranchGUI:Edges','Every drawn adjacency must be exactly one declared earned edge.');
 speed=zeros(numel(entries),1);period=speed;
 for j=1:numel(entries)
  c.check();controller.select(resolved,j);record=controller.selected();at=view.master_indices(j);
  assert(~record.accepted&&strcmp(OrbitContentIdentity_v3(record.orbit),master.record_native_ids{at}));
  speed(j)=record.initial_state(2);period(j)=record.orbit.period;
 end
 ax=nexttile(layout);hold(ax,'on');
 for j=1:numel(segments),ii=segments(j).record_indices;plot(ax,speed(ii),period(ii),'-','Color',[.65 .65 .65]);end
 scatter(ax,speed,period,16,'filled');xlabel(ax,'section v_x');ylabel(ax,'period');grid(ax,'on');
 title(ax,sprintf('%s: %d records, %d earned edges',view.kind,numel(entries),size(drawn,1)));
 for d=1:numel(o.SourceDisplays)
  request=o.SourceDisplays{d};if ~strcmp(request.view_kind,view.kind),continue,end
  c.check();at=request.master_index;j=find(view.master_indices==at);assert(isscalar(j));verify(request.primary_source);
  h=whos('-file',request.primary_source.path);assert(sum([h.bytes])<=o.MaximumDecodedBytes);
  z=load(request.primary_source.path,'orbit','report');orbit=z.orbit;report=z.report;
  assert(isa(orbit,'HybridOrbit_v3')&&nine(report)&&isa(orbit.trajectory,'Trajectory_v3')&& ...
   strcmp(OrbitContentIdentity_v3(orbit),master.record_native_ids{at}));
  controller.select(resolved,j);record=controller.selected();
  assert(equal(record.initial_state,orbit.initial_state)&&equal(record.initial_mode,orbit.initial_mode)&& ...
   equal(record.parameter,orbit.parameter)&&equal(record.orbit.period,orbit.period));
  t=orbit.trajectory.time;
  assert(numel(t)>1&&abs(t(1))<=1e-10&&all(diff(t)>=0)&&abs((t(end)-t(1))-orbit.period)<=1e-9&& ...
   size(orbit.trajectory.state,2)==14&&all(isfinite(orbit.trajectory.state),'all'), ...
   'BranchGUI:SavedTrajectory','A complete saved trajectory is required; no replay is substituted.');
  record.orbit=orbit;frames=controller.frames(1,true,record);assert(~isempty(frames.time));
  eligible=(1:numel(frames.time)).';
  if request.require_bilateral
   angles=frames.state(:,schema.Leg.AngleIndices);rates=frames.state(:,schema.Leg.RateIndices);
   bilateralMode=frames.mode(:,1)==frames.mode(:,2)&frames.mode(:,3)==frames.mode(:,4);
   bilateralState=max(abs([angles(:,1)-angles(:,2),angles(:,3)-angles(:,4), ...
    rates(:,1)-rates(:,2),rates(:,3)-rates(:,4)]),[],2)<=1e-8;
   eligible=find(bilateralMode&bilateralState);assert(~isempty(eligible));
  end
  picks=zeros(1,3);fractions=[0 .25 .5];
  for k=1:3,[~,hit]=min(abs(frames.time(eligible)-fractions(k)*orbit.period));picks(k)=eligible(hit);end
  assert(numel(unique(picks))==3);
  small=figure('Visible','off','Color','w','Position',[60 60 1200 430]);smallCloser=onCleanup(@()close(small));
  tiles=tiledlayout(small,1,3,'TileSpacing','compact','Padding','loose');tiles.OuterPosition=[0 0 1 .86];
  for k=1:3
   sample=picks(k);axisHandle=nexttile(tiles);
   animation=SLIP_Animation_Quad_v3(orbit,[],axisHandle,struct('Visible','off','AnimationMode','Simple','SlowDown',0));
   animation.update(frames.time(sample),frames.state(sample,:).',frames.mode(sample,:).',false);
   title(axisHandle,sprintf('t/T=%.4f',frames.time(sample)/orbit.period));
  end
  annotation(small,'textbox',[.02 .9 .96 .08],'String',sprintf('%s / master %d: actual saved source',view.kind,at), ...
   'EdgeColor','none','HorizontalAlignment','center');
  file=fullfile(o.OutputFolder,sprintf('%s_master_%03d.png',view.kind,at));assert(~isfile(file));exportgraphics(small,file);clear smallCloser;
  images{end+1}=id(file);displays{end+1}=struct('view',view.kind,'view_index',j,'master_index',at, ...
   'source',request.primary_source,'native_id',OrbitContentIdentity_v3(orbit),'frame_count',3,'saved_source_only',true, ...
   'selected_times',frames.time(picks),'selected_states',frames.state(picks,:),'selected_modes',frames.mode(picks,:), ...
   'bilateral_filter_requested',request.require_bilateral,'bilateral_state_tolerance',1e-8);
 end
 views{v}=struct('dataset',view.dataset_stage,'all_records_GUI_loaded_selected_and_native_identity_checked',true, ...
  'catalog_resolved_to_exact_dataset',true,'ordinary_line_count',size(drawn,1),'polyline_count',numel(segments), ...
  'drawn_adjacency_pairs',drawn,'all_drawn_adjacencies_equal_declared_earned_edges',true, ...
  'expected_ordinary_lines',view.ordinary_edge_count,'unowned_GUI_replay_forbidden',true,'new_admissions',0);
 enforceCap();
end
assert(numel(displays)==numel(o.SourceDisplays));title(layout,o.Title,'Interpreter','none');
graphFile=fullfile(o.OutputFolder,'Partial_P1_GUI_graphs.png');exportgraphics(fig,graphFile);clear closer;
for k=1:numel(inputs),c.check();verify(inputs{k});end
after=c.snapshot();assert(after.map_attempts==before.map_attempts&&after.map_unfinished==0);
audit=struct('schema','staged-essential-branch-GUI-and-saved-source-display-audit-v1', ...
 'stage_audit_source',o.StageAudit,'stage_closed_source',o.StageClosed,'views',{views},'folder_discovery',{listed}, ...
 'catalog_folder_override_for_staging_only',folder,'catalog_entry_paths_overridden_for_staging_only',true,'catalog_candidate_bytes_modified',false,'graph_image',id(graphFile), ...
 'animation_images',{images},'actual_saved_sources',{displays},'animation_frame_count',3*numel(displays), ...
 'thin_orbits_replayed',false,'new_maps',0,'new_ODE',0,'new_admissions',0, ...
 'native_point_interface_scope','Saved GUI/geometry/classification/resampling interfaces are uninstrumented; no zero-model-point claim. No propagation requested.', ...
 'manual_visual_QA_pending',true,'method_epoch',{methods},'source_files',{inputs},'run_context',after, ...
 'scalar_metadata_seal_passed',true,'seal_run_context',after);
file=fullfile(o.OutputFolder,'audit.mat');save(file,'audit','-v7');
for k=1:2,z=load(file,'audit');assert(isscalar(z.audit)&&equal(z.audit,audit));end
enforceCap();fprintf('ESSENTIAL_BRANCH_GUI_GREEN views%d savedFrames%d maps0ODE0 visualQApending1\n',numel(views),audit.animation_frame_count);
 function enforceCap()
  listing=dir(fullfile(o.OutputFolder,'**','*'));listing=listing(~[listing.isdir]);
  assert(sum([listing.bytes])+256*1024<=o.MaximumOutputBytes,'BranchGUI:Cap','Retain partial displays and stop on aggregate allocation refusal.');
 end
end
function yes=nine(r),yes=r.accepted&&numel(fieldnames(r.acceptance_gates))==9&&all(structfun(@logical,r.acceptance_gates));end
function yes=goodZero(v),yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&&v.run_context.map_attempts==0&&v.run_context.map_unfinished==0;end
function yes=bound(v,s),yes=any(cellfun(@(x)isequal(x,s),v.result_sources));end
function v=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(isequal(id(v.path),v),'BranchGUI:Changed','An exact saved input or method changed.');end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(order);out={};for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(isequal(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end;end
