function output=ClosedPeriodicBranchPublication_v3(o)
% Saved-only exact-byte delivery of actually closed public continuation files.
% Native providers own wire validation; no solver, replay or admission runs.
r=V3Root_v3();methods=methodEpoch();
if strcmp(o.Action,'methods'),output=struct('sources',{methods});return,end
c=o.RunContext;c.check();
switch o.Action
 case 'controls'
  output=controls(o,c);
 case 'stage'
  output=stage(o,methods,r,c);
 case 'publish'
  output=publish(o,methods,r,c);
 otherwise,error('DirectBranch:Action','Use methods, controls, stage or publish.');
end
end
function output=stage(o,methods,r,c)
required={'Action';'RunContext';'Segments';'CurrentCatalog';'CurrentREADME';'CurrentViews';'OutputFolder'; ...
 'ProofRelativePath';'MaximumDatasetBytes';'MaximumMetadataBytes';'MaximumDecodedBytes';'SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required))&&iscell(o.Segments)&&numel(o.Segments)==2&& ...
 iscell(o.CurrentViews)&&numel(o.CurrentViews)==4&&~isfolder(o.OutputFolder)&& ...
 o.MaximumDatasetBytes>0&&o.MaximumDatasetBytes<=90*1024^2&&o.MaximumMetadataBytes==16*1024^2&&o.MaximumDecodedBytes==512*1024^2);
P=fullfile(r,'P1_Single_Flight_Phase_Continua');
assert(startsWith(canonical(o.OutputFolder),[canonical(fullfile(r,'Research_v3','PKBounding','Campaign_36h_20261108','Publication')) filesep])&& ...
 strcmp(o.CurrentCatalog.path,V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')))&&strcmp(o.CurrentREADME.path,V3Path_v3(fullfile(P,'README.md'))));
proofTarget=canonical(fullfile(P,o.ProofRelativePath));
assert(startsWith(proofTarget,[fullfile(P,'Bifurcation_Audits') filesep])&&strcmp(fileName(proofTarget),'qualification_selected.mat')&&~isfolder(fileparts(proofTarget)));
base=[{o.CurrentCatalog,o.CurrentREADME},cellfun(@(v)v.source,o.CurrentViews,'UniformOutput',false)];
expected=base;owners=cell(1,2);
for k=1:2
 s=o.Segments{k};assert(isequal(sort(fieldnames(s)),sort({'BranchSource';'CheckpointSource';'OutcomeSource';'OwnerClosed';'ProducerSource';'TargetFile';'StableID';'Abbreviation';'DisplayName';'LabelPolicy'})));
 assert(strcmp(fileName(s.TargetFile),s.TargetFile)&&endsWith(s.TargetFile,'.mat')&&~isfile(V3Path_v3(fullfile(P,s.TargetFile)))&& ...
  ismember(s.LabelPolicy,{'generic-origin','all-BE1'})&&~isempty(s.StableID));
 owners{k}=readOne(s.OwnerClosed,'closed',16*1024^2);owner=owners{k};
 assert(owner.result_manifest_complete&&owner.helper_source_unchanged&&owner.shared_core_epoch_unchanged&& ...
  owner.run_context.map_unfinished==0&&same(owner.helper_source,s.ProducerSource)&& ...
  bound(owner,s.BranchSource)&&bound(owner,s.CheckpointSource)&&bound(owner,s.OutcomeSource));
 expected=[expected,{s.BranchSource,s.CheckpointSource,s.OutcomeSource,s.OwnerClosed,s.ProducerSource},reshape(owner.result_sources,1,[])];
end
assert(~strcmp(o.Segments{1}.TargetFile,o.Segments{2}.TargetFile)&&~strcmp(o.Segments{1}.StableID,o.Segments{2}.StableID));
expected=uniqueRefs([expected,methods]);assert(equal(uniqueRefs(o.SourceFiles),expected),'DirectBranch:Readset','Register every exact owner result, source, target baseline and implementation method.');guardAll(expected,c);
catalog=jsondecode(fileread(o.CurrentCatalog.path));originalEntries=catalog.datasets;
assert(~any(ismember({originalEntries.file},cellfun(@(v)v.TargetFile,o.Segments,'UniformOutput',false)))&& ...
 ~any(ismember(cellfun(@(v)char(v),{originalEntries.stable_dataset_id},'UniformOutput',false),cellfun(@(v)v.StableID,o.Segments,'UniformOutput',false))));
mkdir(o.OutputFolder);nativeFolder=fullfile(o.OutputFolder,'native');mkdir(nativeFolder);
segments=cell(1,2);displays=cell(1,2);facts=cell(1,2);newEntries=cell(1,2);
for k=1:2
 s=o.Segments{k};owner=owners{k};snapshot=nativeSnapshot(s.BranchSource,o.MaximumDecodedBytes,c);
 assert(numel(snapshot.index.points)>=2&&numel(snapshot.index.points)<=64&&snapshot.source.bytes<=o.MaximumDatasetBytes);
 assert(strcmp(snapshot.index.storage_version,'BranchSolutionFile_v3:2'));
 outcome=readOne(s.OutcomeSource,'outcome',16*1024^2);
 partial=checkpointFacts(s.CheckpointSource,o.MaximumDecodedBytes);
 assert(strcmp(outcome.run_context.identity,owner.run_context.identity));
 rows=cell(numel(snapshot.records),1);allFine=true;allBE=true;lastQualified=[];
 for j=1:numel(rows)
  record=snapshot.records{j};report=record.report;point=snapshot.index.points{j};
  assert(nine(report)&&isfield(report,'continuation_coordinates')&&isa(report.continuation_coordinates,'double')&& ...
   isequal(size(report.continuation_coordinates),[9 1])&&all(isfinite(report.continuation_coordinates))&& ...
   isfield(report,'essential_storage')&&report.essential_storage.historical_evidence_only&& ...
   ~report.essential_storage.trajectory_available&&report.essential_storage.requires_fresh_replay);
  capture=report.literal_return_capture;
  assert(strcmp(capture.schema,'single-literal-periodic-return-authority-v1')&&capture.original_report_accepted&& ...
   capture.primary_authority_saved_before_compaction_or_extra_checks&&capture.literal_return_capture_callback_passed&& ...
   strcmp(capture.context_identity,owner.run_context.identity)&&bound(owner,capture.source));
  transaction=capture.transaction_id;assert(~isempty(regexp(transaction,'^[0-9a-fA-F-]{36}$','once')));
  qualifierName=['qual-' strrep(transaction,'-','') '.mat'];
  matches=find(cellfun(@(v)strcmp(fileName(v.path),qualifierName)&&strcmp(fileparts(v.path),fileparts(s.BranchSource.path)),owner.result_sources));assert(isscalar(matches));
  qualifierSource=owner.result_sources{matches};receipt=readOne(qualifierSource,'receipt',16*1024^2);
  assert(strcmp(receipt.schema,'additional-reusable-periodic-return-two-fine-qualification-v1')&& ...
   strcmp(receipt.native_id,snapshot.native_ids{j})&&same(receipt.primary_source,capture.source)&& ...
   receipt.original_PSS_accepted&&equal(receipt.original_PSS_nine_gates,report.acceptance_gates)&&numel(receipt.fine_sources)==2);
  fineProof=cell(1,2);passed=false(1,2);
  for f=1:2
   ref=receipt.fine_sources{f};assert(bound(owner,ref));fine=readFine(ref,capture.source);
   passed(f)=isequal(fine.passed,true);
   fineProof{f}=struct('source',ref,'passed',fine.passed,'MaxStep',fine.MaxStep,'literal_failure',struct(), ...
    'classification_present',isfield(fine,'gait'),'raw_source_present',isfield(fine,'raw_replay_source'));
   if isfield(fine,'failure'),fineProof{f}.literal_failure=fine.failure;end
   if isfield(fine,'raw_replay_source'),assert(bound(owner,fine.raw_replay_source));fineProof{f}.raw_source=fine.raw_replay_source;end
   if isfield(fine,'gait')
    fineProof{f}.literal_gait=fine.gait;
    if passed(f)
     assert(strcmp(fine.map_context_identity,owner.run_context.identity)&&fine.gait.flight_count_certain&& ...
      fine.gait.primitive_flight_count==report.classification.primitive_flight_count&& ...
      strcmp(fine.gait.validated_gait_type,report.classification.validated_gait_type)&&isfield(fine,'raw_replay_source'));
    end
   else,assert(~passed(f));end
  end
  canonicalFineStepGuard(cellfun(@(v)v.MaxStep,fineProof));
  assert(isequal(receipt.fine_passed,passed));qualified=receipt.qualified&&all(passed);allFine=allFine&&qualified;
  canonicalBE=qualified&&isequal(receipt.BE1_credit,true)&&strcmp(report.classification.canonical_point_label,'BE1')&&report.classification.canonical_label_qualified&& ...
   report.classification.primitive_flight_count==1&&all(cellfun(@(v)v.passed&&v.classification_present&&v.literal_gait.canonical_label_qualified&&strcmp(v.literal_gait.canonical_point_label,'BE1'),fineProof));
  allBE=allBE&&canonicalBE;if qualified,lastQualified=j;end
  edgeQualificationGuard(point.metadata,j,qualified);
  rows{j}=struct('index',j,'native_id',snapshot.native_ids{j},'literal_coordinates9',report.continuation_coordinates, ...
   'metadata',point.metadata,'original_nine_gates',report.acceptance_gates,'raw_return_source',capture.source, ...
   'capture_transaction_id',transaction,'qualification_source',qualifierSource,'additional_qualified',receipt.qualified, ...
   'fine_passed',passed,'fine_receipts',{fineProof},'literal_primary_classification',report.classification, ...
   'BG1_credit',receipt.BG1_credit,'BE1_credit',receipt.BE1_credit,'canonical_BE1_population_member',canonicalBE, ...
   'source_time_qualification_only',true,'new_admission_or_edge_inferred',false);
 end
 assert(~isempty(lastQualified));
 if strcmp(s.LabelPolicy,'all-BE1'),assert(allBE&&strcmp(s.Abbreviation,'BE1'),'DirectBranch:BE1Scope','BE1 naming requires the entire actual indexed population and both fine classifications.');
 else,assert(strcmp(s.Abbreviation,'B'),'DirectBranch:GenericName','Use generic B for a source-origin stream.');end
 target=fullfile(nativeFolder,s.TargetFile);assert(copyfile(s.BranchSource.path,target));copied=id(target);assert(contentSame(copied,s.BranchSource));
 for pass=1:2,after=nativeSnapshot(copied,o.MaximumDecodedBytes,c);assert(equal(after.index,snapshot.index)&&equal(after.records,snapshot.records));end
 edgeCount=numel(snapshot.index.edges);
 segments{k}=struct('dataset_stage',copied,'source_branch',s.BranchSource,'source_closed',s.OwnerClosed,'target_file',s.TargetFile, ...
  'stable_id',s.StableID,'abbreviation',s.Abbreviation,'point_count',numel(rows),'ordinary_edge_count',edgeCount, ...
  'all_indexed_records_final_fine2_qualified',allFine,'all_indexed_records_canonical_BE1',allBE,'records',{rows});
 displays{k}=struct('segment_index',k,'point_index',lastQualified,'primary_source',rows{lastQualified}.raw_return_source, ...
  'native_id',snapshot.native_ids{lastQualified},'require_bilateral',true);
 facts{k}=struct('owner_closed',s.OwnerClosed,'literal_original_owner_status',owner.execution_status,'literal_original_owner_failure',owner.failure, ...
  'literal_map_counts',selectedCounts(owner.run_context),'outcome_source',s.OutcomeSource,'literal_outcome',outcome,'checkpoint_source',s.CheckpointSource, ...
  'selected_checkpoint_facts',partial,'records',{rows},'index_edges',{snapshot.index.edges},'initializers_are_nonedge',true, ...
  'raw_payload_or_private_runtime_coverage_claimed',false,'source_retirement_authorized',false);
 entry=blankEntry(originalEntries(1));entry.file=s.TargetFile;entry.id='C1';entry.continuum_id='C1';entry.continuum_number=1;
 if isfield(entry,'file_scope'),entry.file_scope='v3-root';entry.file=strrep(fullfile('P1_Single_Flight_Phase_Continua',s.TargetFile),filesep,'/');end
 if isfield(entry,'aliases'),entry.aliases={s.TargetFile};end
 entry.dataset_key=s.StableID;entry.stable_dataset_id=s.StableID;entry.abbreviation=s.Abbreviation;entry.display_name=s.DisplayName;
 entry.solution_count=numel(rows);entry.component_count=numel(unique(conncomp(graph(cellfun(@(v)v.from,snapshot.index.edges),cellfun(@(v)v.to,snapshot.index.edges),[],numel(rows)))));
 entry.dataset_type='closed_public_native_continuation_segment';entry.dataset_role='source_qualified_partial_native_stream';
 entry.dataset_sha256=copied.sha256;entry.physical_parameter=snapshot.records{1}.orbit.properties.parameter;
 entry.partial=true;entry.canonical_branch_name_established=false;entry.all_points_final_fine2_qualification_verified=allFine;
 entry.ordinary_edge_count=edgeCount;entry.requires_fresh_replay_for_trajectory_operations=true;
 entry.note='Exact byte adoption of one actually closed public continuation artifact. Two initializer records remain NONEDGE; only explicit index edges are drawn. Saved true/false qualification and canonical credit are retained; no complete family/range/endpoint or raw-runtime restoration is claimed.';
 newEntries{k}=entry;
end
ledger=struct('schema','closed-public-continuation-source-time-qualification-ledger-v1','segments',{facts},'raw_sources_HOLD',true, ...
 'new_qualification_or_admission_performed',false,'old_datasets_or_graphs_modified',false,'run_context',c.snapshot());
ledgerFile=fullfile(o.OutputFolder,'qualification_selected.mat');savePlain(ledgerFile,'ledger',ledger);proof=id(ledgerFile);
for k=1:2,newEntries{k}.proof_sidecar=struct('file',strrep(fullfile('P1_Single_Flight_Phase_Continua',o.ProofRelativePath),filesep,'/'),'sha256',proof.sha256,'path_anchor','v3-root');catalog.datasets(end+1)=newEntries{k};end
catalogPrefixGuard(struct('datasets',originalEntries),catalog);
catalogFile=fullfile(nativeFolder,'Branch_Catalog_v3.json');writeJSON(catalogFile,catalog);
readme=fileread(o.CurrentREADME.path);appendix=sprintf('\n\n## Closed reusable native continuation segments\n\nTwo exact closed public artifacts are available separately from the existing master graph. Their catalog-bound ledger retains original owner status, fine2/label flags, independent9 coordinates, nonedge initializers and explicit earned edges. Existing master/induced datasets are unchanged; complete scientific range and private-runtime restoration are not claimed.\n');
for k=1:2,appendix=[appendix,sprintf('\n- [%s](%s): %d indexed occurrences, %d explicit ordinary edges; source-time final-fine2 population flag %d.\n',segments{k}.target_file,readmeLink(P,segments{k}.target_file),segments{k}.point_count,segments{k}.ordinary_edge_count,segments{k}.all_indexed_records_final_fine2_qualified)];end
readmeFile=fullfile(o.OutputFolder,'README_candidate.md');writeText(readmeFile,[readme appendix]);
output=struct('schema','closed-public-continuation-byte-candidate-v1','passed',true,'published_to_P1',false, ...
 'helper_source',id(which(mfilename)),'segments',{segments},'source_displays',{displays},'current_catalog',o.CurrentCatalog, ...
 'current_README',o.CurrentREADME,'current_views',{o.CurrentViews},'catalog_candidate',id(catalogFile),'README_candidate',id(readmeFile), ...
 'qualification_source',proof,'proof_relative_path',o.ProofRelativePath,'source_manifest',{expected},'methods',{methods}, ...
 'two_complete_native_readbacks_equal',true,'new_maps',0,'new_ODE',0,'new_admission_or_edge_created',false,'run_context',c.snapshot());
savePlain(fullfile(o.OutputFolder,'stage_audit.mat'),'output',output);guardAll(expected,c);
listing=dir(fullfile(o.OutputFolder,'**','*'));listing=listing(~[listing.isdir]);
assert(sum([listing.bytes])-sum(cellfun(@(v)v.dataset_stage.bytes,segments))+256*1024<=o.MaximumMetadataBytes);
end
function snapshot=nativeSnapshot(source,cap,c)
verify(source);h=whos('-file',source.path);assert(sum([h.bytes])<=cap,'DirectBranch:ReadAllocation','The whole native file has a finite WHOS allocation; this is not peak RSS.');
ix=BranchSolutionFile_v3.index(source.path);records=cell(numel(ix.points),1);ids=records;
for k=1:numel(records)
 c.check();[a,b,m]=BranchSolutionFile_v3.loadSolutions(source.path,k);orbit=a{1};
 records{k}=struct('orbit',plainNative(orbit),'report',plainNative(b{1}),'metadata',plainNative(m{1}));ids{k}=OrbitContentIdentity_v3(orbit);
 C1ScientificDigest_v3(records{k});
end
verify(source);snapshot=struct('source',source,'index',ix,'records',{records},'native_ids',{ids});
end
function value=plainNative(value)
cls=builtin('class',value);
if ismember(cls,{'HybridOrbit_v3','Trajectory_v3'})
 assert(isscalar(value));propertiesList=properties(value);body=struct();for k=1:numel(propertiesList),name=propertiesList{k};body.(name)=plainNative(value.(name));end
 value=struct('source_class',cls,'properties',body);
elseif strcmp(cls,'struct')
 names=fieldnames(value);for k=1:numel(value),for j=1:numel(names),name=names{j};value(k).(name)=plainNative(value(k).(name));end,end
elseif strcmp(cls,'cell')
 for k=1:numel(value),value{k}=plainNative(value{k});end
else
 assert(ismember(cls,{'double','single','logical','char','string','uint8','uint16','uint32','uint64','int8','int16','int32','int64'}),'DirectBranch:UnknownValue','Only provider-validated native/plain data are compared.');
end
end
function counts=selectedCounts(snapshot)
counts=struct();for name={'identity','map_attempts','map_completed','map_unfinished'},counts.(name{1})=snapshot.(name{1});end
counts.entire_model_or_Root_cost_instrumented=false;
end
function facts=checkpointFacts(source,cap)
summary=readOne(source,'summary',cap);facts=struct('whole_checkpoint_coverage_claimed',false);
for name={'status','new_points','new_edges','qualified_points','final_output_count','failure','current_pair','next_step','next_derivative_index','persistence_completion_confirmed'}
 if isfield(summary,name{1}),facts.(name{1})=summary.(name{1});end
end
for name={'pending_admission','pending_result','pending_batch'}
 if isfield(summary,name{1})
  value=summary.(name{1});facts.([name{1} '_present'])=~isempty(value)&&(~isstruct(value)||~isempty(fieldnames(value)));
 end
end
C1ScientificDigest_v3(facts);
end
function fine=readFine(source,primarySource)
verify(source);h=whos('-file',source.path);assert(isequal(sort({h.name}),sort({'fine','primary_source'}))&&sum([h.bytes])<=64*1024^2);
z=loadQuiet(source.path,{'fine','primary_source'});fine=z.fine;assert(same(z.primary_source,primarySource));
if isfield(fine,'source_identity'),assert(same(z.primary_source,fine.source_identity));else,assert(~fine.passed);end
verify(source);
end
function value=readOne(source,name,cap)
verify(source);h=whos('-file',source.path);at=find(strcmp({h.name},name));assert(isscalar(at)&&strcmp(h(at).class,'struct')&&isequal(h(at).size,[1 1])&&h(at).bytes<=cap);
z=loadQuiet(source.path,{name});value=z.(name);verify(source);
end
function z=loadQuiet(file,names)
settings=warning('query','all');[message,identifier]=lastwarn;cleanup=onCleanup(@()restoreWarnings(settings,message,identifier));warning('on','all');lastwarn('');z=[];messages=evalc('z=load(file,names{:});');clear cleanup;
assert(isempty(messages),'DirectBranch:LoadMessages','Preserve a warning-bearing source under HOLD.');
end
function restoreWarnings(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function value=blankEntry(sample),value=sample;for name=fieldnames(value).',value.(name{1})=[];end,end
function publication=publish(o,methods,r,c)
required={'Action';'RunContext';'StageAudit';'StageClosed';'GUIAudit';'GUIClosed';'VisualReview'; ...
 'V2Baseline';'ReadIndex';'TargetFolder';'OutputFolder';'MaximumMetadataBytes';'SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required))&&o.MaximumMetadataBytes==16*1024^2&&~isfolder(o.OutputFolder));
P=fullfile(r,'P1_Single_Flight_Phase_Continua');assert(strcmp(canonical(o.TargetFolder),P));
base={o.StageAudit,o.StageClosed,o.GUIAudit,o.GUIClosed,o.V2Baseline,o.ReadIndex};guardAll(base,c);
stageAudit=readOne(o.StageAudit,'output',16*1024^2);stageOwner=readOne(o.StageClosed,'closed',16*1024^2);
gui=readOne(o.GUIAudit,'audit',16*1024^2);guiOwner=readOne(o.GUIClosed,'closed',16*1024^2);
assert(strcmp(stageAudit.schema,'closed-public-continuation-byte-candidate-v1')&&stageAudit.passed&&~stageAudit.published_to_P1&& ...
 goodZero(stageOwner)&&goodZero(guiOwner)&&bound(stageOwner,o.StageAudit)&&bound(guiOwner,o.GUIAudit)&& ...
 same(stageOwner.helper_source,stageAudit.helper_source)&&same(stageAudit.helper_source,id(which(mfilename)))&& ...
 strcmp(stageAudit.run_context.identity,stageOwner.run_context.identity)&& ...
 strcmp(gui.schema,'closed-public-branch-six-view-GUI-and-saved-source-display-audit-v1')&&gui.passed&& ...
 same(gui.stage_audit_source,o.StageAudit)&&same(gui.stage_closed_source,o.StageClosed)&& ...
 strcmp(gui.run_context.identity,guiOwner.run_context.identity)&&~gui.thin_orbits_replayed&& ...
 gui.new_maps==0&&gui.new_ODE==0&&numel(gui.views)==6&&gui.animation_frame_count==6);
assert(any(cellfun(@(q)same(q,guiOwner.helper_source),gui.methods)));
images=[{gui.graph_image},reshape(gui.animation_images,1,[])];review=o.VisualReview;
assert(review.passed&&review.reviewed_all_images&&~review.new_render_performed&&numel(review.images)==3);
for k=1:3,verify(images{k});assert(equal(images{k},review.images{k})&&bound(guiOwner,images{k}));end
old=cellfun(@(q)q.source,stageAudit.current_views,'UniformOutput',false);
fresh=cellfun(@(q)q.dataset_stage,stageAudit.segments,'UniformOutput',false);
for k=1:6
 q=gui.views{k};assert(q.all_drawn_pairs_equal_explicit_source_edges&&q.all_saved_native_ids_match_GUI_selected_records&&q.catalog_resolves_exact_source);
 if k<=4,assert(same(q.source,old{k}));else,s=stageAudit.segments{k-4};assert(same(q.source,s.dataset_stage)&&q.point_count==s.point_count&&q.ordinary_edge_count==s.ordinary_edge_count);end
end
for k=1:2
 d=gui.actual_saved_sources{k};s=stageAudit.source_displays{k};assert(d.saved_source_only&&d.frame_count==3&&d.bilateral_filter_requested&& ...
 d.segment_index==k&&d.point_index==s.point_index&&same(d.source,s.primary_source)&&strcmp(d.native_id,s.native_id));
end
candidateRefs=[fresh,{stageAudit.catalog_candidate,stageAudit.README_candidate,stageAudit.qualification_source}];
for k=1:numel(candidateRefs),verify(candidateRefs{k});assert(bound(stageOwner,candidateRefs{k}));end
oldCatalog=id(V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')));oldReadme=id(V3Path_v3(fullfile(P,'README.md')));
assert(same(oldCatalog,stageAudit.current_catalog)&&same(oldReadme,stageAudit.current_README));
proof=canonical(fullfile(P,stageAudit.proof_relative_path));sidecar=fileparts(proof);
assert(startsWith(sidecar,[fullfile(P,'Bifurcation_Audits') filesep])&&isfolder(fileparts(sidecar))&& ...
 ~isfolder(sidecar)&&~isfile(sidecar)&&strcmp(fileName(proof),'qualification_selected.mat'));
currentCatalog=jsondecode(fileread(oldCatalog.path));candidateCatalog=jsondecode(fileread(stageAudit.catalog_candidate.path));
catalogPrefixGuard(currentCatalog,candidateCatalog);
targets=cell(1,2);
for k=1:2
 s=stageAudit.segments{k};targets{k}=fullfile(P,s.target_file);assert(strcmp(fileName(targets{k}),s.target_file)&&~isfile(targets{k})&&~isfolder(targets{k}));
 [entry,resolution]=ResolveNamedCatalog_v3(candidateCatalog,s.stable_id);assert(resolution.is_unique&&isscalar(entry)&& ...
 strcmp(datasetPath(entry,P),canonical(fullfile(P,s.target_file)))&&strcmp(entry.dataset_sha256,s.dataset_stage.sha256)&& ...
 entry.solution_count==s.point_count&&entry.ordinary_edge_count==s.ordinary_edge_count&& ...
 strcmp(proofPath(entry,P),proof)&&strcmp(entry.proof_sidecar.sha256,stageAudit.qualification_source.sha256));
end
assert(~strcmp(targets{1},targets{2}));
inputs=uniqueRefs([base,{oldCatalog,oldReadme},old,candidateRefs,images, ...
 reshape(stageAudit.source_manifest,1,[]),reshape(stageAudit.methods,1,[]),reshape(gui.source_files,1,[]),methods]);
assert(equal(uniqueRefs(o.SourceFiles),inputs),'DirectBranch:Readset','Register all exact inputs and the whole P1 publication lease.');guardAll(inputs,c);
v2=fullfile(fileparts(r),'SLIP_Quadruped');p2=fullfile(r,'P2_Double_Flight_Phase_Continua');
beforeV2=treeIdentity(v2,{},c);beforeP2=treeIdentity(p2,{},c);
replaced={oldReadme,oldCatalog};changedPaths={oldReadme.path,oldCatalog.path};beforeP1=treeIdentity(P,changedPaths,c);
baseline=readOne(o.V2Baseline,'inventory',64*1024^2);
expected=cellfun(@(v)rmfield(v,{'hardlink_count','device_id','inode_id'}),baseline.files,'UniformOutput',false);
assert(equal(beforeV2.files,expected)&&equal(beforeV2.links,baseline.symbolic_links)&&equal(beforeV2.directories,baseline.directories), ...
 'DirectBranch:V2','Preserve the complete original protected v2 baseline.');
mkdir(o.OutputFolder);backupFolder=fullfile(o.OutputFolder,'rollback');mkdir(backupFolder);
backups=cell(1,2);pending=cell(1,4);candidates=[fresh,{stageAudit.README_candidate,stageAudit.catalog_candidate}];
installTargets=[targets,{oldReadme.path,oldCatalog.path}];
for k=1:2,backups{k}=fullfile(backupFolder,fileName(replaced{k}.path));assert(copyfile(replaced{k}.path,backups{k})&&contentSame(id(backups{k}),replaced{k}));end
for k=1:4,pending{k}=[installTargets{k} '.closed-branch.pending'];assert(~isfile(pending{k})&&~isfolder(pending{k}));assert(copyfile(candidates{k}.path,pending{k})&&contentSame(id(pending{k}),candidates{k}));end
plan=struct('schema','additive-closed-public-branch-publication-plan-v1','stage',o.StageAudit,'stage_closed',o.StageClosed, ...
 'GUI',o.GUIAudit,'GUI_closed',o.GUIClosed,'visual_review',review,'new_targets',{targets},'candidates',{candidates}, ...
 'replaced',{replaced},'backups',{cellfun(@id,backups,'UniformOutput',false)},'pending',{pending}, ...
 'proof_source',stageAudit.qualification_source,'proof_destination',proof,'read_index',o.ReadIndex, ...
 'protected_v2_baseline',o.V2Baseline,'full_v2_before',beforeV2,'full_P2_before',beforeP2,'old_P1_before',beforeP1,'run_context',c.snapshot());
planFile=fullfile(o.OutputFolder,'publication_plan.mat');savePlain(planFile,'plan',plan);guardAll(inputs,c);
createdSidecar=false;installed=false(1,4);
try
 [made,msg,msgid]=mkdir(sidecar);assert(made&&isempty(msg)&&isempty(msgid));createdSidecar=true;
 assert(copyfile(stageAudit.qualification_source.path,proof)&&contentSame(id(proof),stageAudit.qualification_source));
 for k=1:4
  if k<=2,assert(~isfile(installTargets{k})&&~isfolder(installTargets{k}));else,verify(replaced{k-2});end
  assert(movefile(pending{k},installTargets{k},'f'));installed(k)=true;assert(contentSame(id(installTargets{k}),candidates{k}));
 end % The catalog is the final installation operation.
 current=cellfun(@id,targets,'UniformOutput',false);
 for k=1:2
  expectedSnapshot=nativeSnapshot(fresh{k},512*1024^2,c);
  for pass=1:2,actual=nativeSnapshot(current{k},512*1024^2,c);assert(equal(actual.index,expectedSnapshot.index)&&equal(actual.records,expectedSnapshot.records));end
 end
 installedCatalog=jsondecode(fileread(oldCatalog.path));
 for k=1:2
  [entry,resolution]=ResolveNamedCatalog_v3(installedCatalog,stageAudit.segments{k}.stable_id);
  assert(resolution.is_unique&&strcmp(entry.file,stageAudit.segments{k}.target_file)&&strcmp(RoundSHA256_v3(fullfile(P,entry.file)),entry.dataset_sha256)&& ...
   strcmp(RoundSHA256_v3(fullfile(P,entry.proof_sidecar.file)),entry.proof_sidecar.sha256));
 end
 afterV2=treeIdentity(v2,{},c);afterP2=treeIdentity(p2,{},c);afterP1=treeIdentity(P,[changedPaths,targets,{sidecar}],c);
 assert(equal(beforeV2,afterV2)&&equal(beforeP2,afterP2)&&equal(beforeP1,afterP1));guardUnchanged(inputs,changedPaths,c);
 publication=struct('schema','additive-closed-public-branch-publication-audit-v1','published_to_P1',true,'current_datasets',{current}, ...
  'current_catalog',id(oldCatalog.path),'current_README',id(oldReadme.path),'current_proof',id(proof),'stage_audit',o.StageAudit, ...
  'actual_stage_closed',o.StageClosed,'GUI_audit',o.GUIAudit,'actual_GUI_closed',o.GUIClosed,'visual_review',review, ...
  'publication_plan',id(planFile),'full_v2_before',beforeV2,'full_v2_after',afterV2,'full_P2_before',beforeP2,'full_P2_after',afterP2, ...
  'old_P1_before',beforeP1,'old_P1_after',afterP1,'two_complete_native_readbacks_equal',true,'catalog_installed_last',true, ...
  'original_native_branch_bytes_preserved',true,'all_unreplaced_sources_unchanged',true,'source_files',{inputs},'methods',{methods}, ...
  'new_qualification_alias_or_edge_created',false,'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
 file=fullfile(o.OutputFolder,'publication.mat');savePlain(file,'publication',publication);
 auditFile=fullfile(sidecar,'publication_audit.mat');assert(copyfile(file,auditFile)&&contentSame(id(file),id(auditFile)));
 listing=dir(fullfile(o.OutputFolder,'**','*'));listing=listing(~[listing.isdir]);
 assert(sum([listing.bytes])+id(proof).bytes+id(auditFile).bytes+512*1024<=o.MaximumMetadataBytes, ...
  'DirectBranch:MetadataCap','Retain all partial proof; no automatic metadata allocation increase.');
 guardUnchanged(inputs,changedPaths,c);for k=1:4,assert(contentSame(id(installTargets{k}),candidates{k}));end
catch err
 for k=1:2,rollbackRestoreGuard(id(replaced{k}.path),replaced{k},candidates{k+2},installed(k+2));assert(contentSame(id(backups{k}),replaced{k}));end
 for k=1:2,assert(copyfile(backups{k},replaced{k}.path,'f'));verify(replaced{k});end
 for k=1:2,if installed(k),assert(contentSame(id(targets{k}),fresh{k}));delete(targets{k});end,end
 for k=1:4,if isfile(pending{k}),assert(contentSame(id(pending{k}),candidates{k}));delete(pending{k});end,end
 if createdSidecar
  listing=dir(sidecar);listing=listing(~ismember({listing.name},{'.','..'}));
  assert(all(~[listing.isdir])&&all(ismember({listing.name},{'qualification_selected.mat','publication_audit.mat'})), ...
   'DirectBranch:Rollback','Preserve an unexpected sidecar member for review.');
  for k=1:numel(listing)
   owned=fullfile(sidecar,listing(k).name);assert(~java.nio.file.Files.isSymbolicLink(java.io.File(owned).toPath()));
   expectedRef=stageAudit.qualification_source;if strcmp(listing(k).name,'publication_audit.mat'),expectedRef=id(fullfile(o.OutputFolder,'publication.mat'));end
   assert(contentSame(id(owned),expectedRef));delete(owned);
  end
  rmdir(sidecar);
 end
 rethrow(err)
end
for k=1:2,assert(contentSame(id(backups{k}),replaced{k}));delete(backups{k});end
rmdir(backupFolder);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('CLOSED_PUBLIC_BRANCHES_PUBLISHED datasets2 nativeBytesUnchanged1 twoNativeReads2 oldP1P2V2protected1 maps0\n');
end
function guardUnchanged(refs,changedPaths,c)
for k=1:numel(refs),c.check();if ~ismember(refs{k}.path,changedPaths),verify(refs{k});end,end
end
function yes=goodZero(v)
yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&& ...
 v.run_context.map_attempts==0&&v.run_context.map_completed==0&&v.run_context.map_unfinished==0;
end

function savePlain(file,name,value),assert(~isfile(file));payload=struct();payload.(name)=value;save(file,'-struct','payload','-v7');for k=1:2,z=load(file,name);assert(equal(z.(name),value));end,end
function writeJSON(file,value),writeText(file,jsonencode(value,PrettyPrint=true));end
function writeText(file,text),assert(~isfile(file));f=fopen(file,'w');assert(f>=0);cleanup=onCleanup(@()fclose(f));fprintf(f,'%s\n',text);end
function yes=nine(report),names={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'};yes=report.accepted&&isstruct(report.acceptance_gates)&&isequal(sort(fieldnames(report.acceptance_gates)),sort(names(:)))&&all(cellfun(@(n)isequal(report.acceptance_gates.(n),true),names));end
function yes=bound(owner,ref),yes=any(cellfun(@(v)same(v,ref),owner.result_sources));end
function yes=same(a,b),yes=strcmp(a.path,b.path)&&contentSame(a,b);end
function yes=contentSame(a,b),yes=strcmp(a.sha256,b.sha256)&&(~isfield(a,'bytes')||~isfield(b,'bytes')||a.bytes==b.bytes);end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function guardAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function v=id(file),d=dir(file);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function verify(ref),assert(isequal(id(ref.path),ref),'DirectBranch:Changed','An exact closed source, artifact or method changed.');end
function name=fileName(path),[~,name,extension]=fileparts(path);name=[name extension];end
function path=canonical(path),path=char(java.io.File(path).getCanonicalPath());end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(order),ref=refs{order(k)};if ~isempty(out)&&strcmp(out{end}.path,ref.path),assert(isequal(out{end},ref));else,out{end+1}=ref;end,end;end
function methods=methodEpoch(),names={mfilename,'V3Root_v3','V3Path_v3','BranchSolutionFile_v3','HybridOrbit_v3','Trajectory_v3','OrbitContentIdentity_v3','QuadrupedSchema_v3','C1ScientificDigest_v3','RoundSHA256_v3','ResolveNamedCatalog_v3','CatalogPhysicalParameter_v3'};methods=cellfun(@(n)id(which(n)),names,'UniformOutput',false);end
function path=datasetPath(entry,P)
base=P;if isfield(entry,'file_scope')&&strcmp(entry.file_scope,'v3-root'),base=V3Root_v3();end
path=entry.file;if ~java.io.File(path).isAbsolute(),path=fullfile(base,path);end;path=canonical(V3Path_v3(path));
end
function path=proofPath(entry,P)
q=entry.proof_sidecar;base=P;
if isfield(q,'path_anchor')
 if strcmp(q.path_anchor,'v3-root'),base=V3Root_v3();
 elseif strcmp(q.path_anchor,'catalog_directory'),base=fileparts(V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')));
 else,error('DirectBranch:ProofAnchor','Unknown proof path anchor.');end
end
path=q.file;if ~java.io.File(path).isAbsolute(),path=fullfile(base,path);end;path=canonical(V3Path_v3(path));
end
function link=readmeLink(P,file)
from=java.io.File(fileparts(V3Path_v3(fullfile(P,'README.md')))).toPath();to=java.io.File(fullfile(P,file)).toPath();
relative=from.relativize(to);link=strrep(char(relative.toString()),filesep,'/');
end
function out=treeIdentity(root,excluded,c)
assert(isfolder(root)&&~java.nio.file.Files.isSymbolicLink(java.io.File(root).toPath()));stack={root};files={};links={};directories={};
while ~isempty(stack)
 c.check();folder=stack{end};stack(end)=[];listing=dir(folder);
 for k=1:numel(listing)
  if ismember(listing(k).name,{'.','..'}),continue,end
  file=fullfile(folder,listing(k).name);if any(cellfun(@(p)strcmp(file,p)||startsWith(file,[p filesep]),excluded)),continue,end
  relative=file(numel(root)+2:end);path=java.io.File(file).toPath();
  if java.nio.file.Files.isSymbolicLink(path),links{end+1}=struct('relative_path',relative,'literal_target',char(java.nio.file.Files.readSymbolicLink(path).toString()),'target_followed',false);
  elseif listing(k).isdir,directories{end+1}=relative;stack{end+1}=file;
  else,files{end+1}=struct('relative_path',relative,'bytes',listing(k).bytes,'sha256',RoundSHA256_v3(file));end
 end
end
if ~isempty(files),[~,order]=sort(cellfun(@(v)v.relative_path,files,'UniformOutput',false));files=files(order);end
if ~isempty(links),[~,order]=sort(cellfun(@(v)v.relative_path,links,'UniformOutput',false));links=links(order);end
out=struct('files',{files},'links',{links},'directories',{sort(directories)});
end
function control=controls(o,c)
assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'OutputFolder';'SourceFiles'}))&&~isfolder(o.OutputFolder));
guardAll(o.SourceFiles,c);expected=methodEpoch();assert(all(cellfun(@(q)any(cellfun(@(p)same(p,q),o.SourceFiles)),expected)));
mkdir(o.OutputFolder);positive=0;negative=0;
m=struct('edge_enabled',false);edgeQualificationGuard(m,1,true);edgeQualificationGuard(m,2,true);positive=positive+2;
m=struct('edge_enabled',true,'edge_from',2);edgeQualificationGuard(m,3,true);positive=positive+1;
m=struct('edge_enabled',false);edgeQualificationGuard(m,4,false);positive=positive+1;
refuse(@()edgeQualificationGuard(struct('edge_enabled',true,'edge_from',1),2,true),'DirectBranch:Initializer');negative=negative+1;
refuse(@()edgeQualificationGuard(struct('edge_enabled',true,'edge_from',2),3,false),'DirectBranch:UnqualifiedEdge');negative=negative+1;
refuse(@()edgeQualificationGuard(struct('edge_enabled',false),1,false),'DirectBranch:Initializer');negative=negative+1;
old=struct('datasets',struct('file','old.mat','value',false));candidate=old;candidate.datasets(2)=struct('file','new1.mat','value',true);candidate.datasets(3)=struct('file','new2.mat','value',true);
catalogPrefixGuard(old,candidate);positive=positive+1;
bad=candidate;bad.datasets(1).value=true;refuse(@()catalogPrefixGuard(old,bad),'DirectBranch:CatalogPrefix');negative=negative+1;
bad=candidate;bad.datasets(3)=[];refuse(@()catalogPrefixGuard(old,bad),'DirectBranch:CatalogPrefix');negative=negative+1;
% Real schema2 provider roundtrip with deliberately synthetic data.
sourceFile=fullfile(o.OutputFolder,'native_fixture.mat');BranchSolutionFile_v3.initialize(sourceFile,struct('synthetic_control_only',true));
orbit=HybridOrbit_v3();orbit.initial_state=zeros(14,1);orbit.initial_mode=zeros(4,1);orbit.parameter=ones(10,1);orbit.period=1;
orbit.stride_displacement=[1;0];orbit.return_policy_name="FirstReturn";
for k=1:3
 orbit.initial_state(2)=k;metadata=struct('component_identity','fixture','classification','B','nativeE',k,'signedmeanU',1, ...
  'provenance',struct('synthetic_control',true),'edge_enabled',k==3);if k==3,metadata.edge_from=2;end
 BranchSolutionFile_v3.append(sourceFile,orbit,struct('synthetic_control_only',true,'retained_false',false,'signed_zero',-0),metadata);
end
source=id(sourceFile);before=nativeSnapshot(source,16*1024^2,c);copy=fullfile(o.OutputFolder,'native_fixture_copy.mat');assert(copyfile(sourceFile,copy));
for pass=1:2,after=nativeSnapshot(id(copy),16*1024^2,c);assert(equal(before.index,after.index)&&equal(before.records,after.records));end
canonicalFineStepGuard([.0005 .00025]);positive=positive+1;
refuse(@()canonicalFineStepGuard([.0005 .0005]),'DirectBranch:FineSteps');negative=negative+1;
refuse(@()canonicalFineStepGuard([.001 .00025]),'DirectBranch:FineSteps');negative=negative+1;
original=source;candidate=id(copy);candidate.sha256=repmat('1',1,64);
rollbackRestoreGuard(original,original,candidate,false);rollbackRestoreGuard(candidate,original,candidate,true);positive=positive+2;
unknown=original;unknown.sha256=repmat('2',1,64);
refuse(@()rollbackRestoreGuard(unknown,original,candidate,true),'DirectBranch:RollbackOwnership');negative=negative+1;
refuse(@()rollbackRestoreGuard(candidate,original,candidate,false),'DirectBranch:RollbackOwnership');negative=negative+1;
positive=positive+1;bad=source;bad.sha256=repmat('0',1,64);refuse(@()verify(bad),'DirectBranch:Changed');negative=negative+1;
control=struct('schema','closed-public-branch-publication-source-and-native-controls-v1','passed',true,'positive_count',positive, ...
 'negative_count',negative,'synthetic_fixture_only',true,'two_complete_native_readbacks_equal',true,'no_P1_inputs_or_writes',true, ...
 'scientific_admission_or_qualification_performed',false,'source_files',{o.SourceFiles},'methods',{expected},'run_context',c.snapshot());
savePlain(fullfile(o.OutputFolder,'controls.mat'),'control',control);guardAll(o.SourceFiles,c);
end
function edgeQualificationGuard(metadata,index,qualified)
if index<=2
 assert(~metadata.edge_enabled&&(~isfield(metadata,'edge_from')||isempty(metadata.edge_from))&&qualified, ...
  'DirectBranch:Initializer','Both fresh fixed-state initializer records are qualified NONEDGE occurrences.');
elseif metadata.edge_enabled
 assert(qualified&&metadata.edge_from>=1&&metadata.edge_from==fix(metadata.edge_from)&&metadata.edge_from<index, ...
  'DirectBranch:UnqualifiedEdge','An explicit incoming source edge requires the actual qualified right endpoint.');
end
end
function catalogPrefixGuard(old,candidate)
assert(numel(candidate.datasets)==numel(old.datasets)+2&&equal(candidate.datasets(1:numel(old.datasets)),old.datasets), ...
 'DirectBranch:CatalogPrefix','Preserve every original catalog entry and append exactly two explicit new datasets.');
end
function refuse(f,identifier)
held=false;try,f();catch err,held=strcmp(err.identifier,identifier);end
assert(held,'DirectBranch:Control','The declared counterexample did not refuse with its exact cause.');
end
function canonicalFineStepGuard(steps)
assert(isequal(steps,[.0005 .00025]),'DirectBranch:FineSteps','Retain the actual ordered canonical fine pair; duplicate or coarser wrappers do not satisfy it.');
end
function rollbackRestoreGuard(current,original,candidate,ownedInstalled)
assert(contentSame(current,original)||(ownedInstalled&&contentSame(current,candidate)), ...
 'DirectBranch:RollbackOwnership','Preserve unexpected current metadata and owned backups under HOLD; do not overwrite unrelated bytes.');
end
