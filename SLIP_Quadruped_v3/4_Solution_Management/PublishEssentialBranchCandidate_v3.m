function publication=PublishEssentialBranchCandidate_v3(o)
% Install a qualified, GUI-reviewed candidate with catalog-last replacement.
% Qualification and graph construction belong to the already closed stage.
c=o.RunContext;c.check();r=V3Root_v3();
required={'RunContext','StageAudit','StageClosed','StageHelper','GUIAudit','GUIClosed','VisualReview', ...
 'V2Baseline','TargetFolder','ProofRelativePath','ReadIndex','OutputFolder','MaximumMetadataBytes','SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required(:)))&&o.MaximumMetadataBytes==16*1024^2&&~isfolder(o.OutputFolder));
P=fullfile(r,'P1_Single_Flight_Phase_Continua');assert(strcmp(canonical(o.TargetFolder),P));
base={o.StageAudit,o.StageClosed,o.StageHelper,o.GUIAudit,o.GUIClosed,o.V2Baseline,o.ReadIndex};
for k=1:numel(base),verify(base{k});end
z=load(o.StageAudit.path,'output');stage=z.output;z=load(o.StageClosed.path,'closed');stageOwner=z.closed;
z=load(o.GUIAudit.path,'audit');gui=z.audit;z=load(o.GUIClosed.path,'closed');guiOwner=z.closed;
assert(stage.passed&&~stage.published_to_P1&&goodZero(stageOwner)&&goodZero(guiOwner)&& ...
 bound(stageOwner,o.StageAudit)&&bound(guiOwner,o.GUIAudit)&&isequal(stageOwner.helper_source,o.StageHelper)&& ...
 strcmp(stage.run_context.identity,stageOwner.run_context.identity)&& ...
 strcmp(gui.schema,'staged-essential-branch-GUI-and-saved-source-display-audit-v1')&& ...
 isequal(gui.stage_audit_source,o.StageAudit)&&isequal(gui.stage_closed_source,o.StageClosed)&& ...
 strcmp(gui.run_context.identity,guiOwner.run_context.identity)&&gui.scalar_metadata_seal_passed&& ...
 ~gui.thin_orbits_replayed&&gui.new_maps==0&&gui.new_ODE==0&&numel(gui.views)==numel(stage.views));
images=[{gui.graph_image},gui.animation_images];review=o.VisualReview;
assert(review.passed&&review.reviewed_all_images&&~review.new_render_performed&& ...
 numel(review.images)==numel(images)&&gui.animation_frame_count==3*numel(gui.actual_saved_sources));
for k=1:numel(images),verify(images{k});assert(isequal(images{k},review.images{k})&&bound(guiOwner,images{k}));end
for k=1:numel(stage.views)
 assert(gui.views{k}.all_records_GUI_loaded_selected_and_native_identity_checked&& ...
  gui.views{k}.catalog_resolved_to_exact_dataset&&gui.views{k}.all_drawn_adjacencies_equal_declared_earned_edges&& ...
  gui.views{k}.ordinary_line_count==stage.views{k}.ordinary_edge_count&& ...
  isequal(gui.views{k}.dataset,stage.views{k}.dataset_stage));
end
for ref={stage.qualification_source,stage.catalog_candidate,stage.README_candidate},verify(ref{1});assert(bound(stageOwner,ref{1}));end
catalog=jsondecode(fileread(stage.catalog_candidate.path));
proof=canonical(fullfile(P,o.ProofRelativePath));sidecar=fileparts(proof);
assert(startsWith(sidecar,[fullfile(P,'Bifurcation_Audits') filesep])&&~isfolder(sidecar)&& ...
 strcmp(fileName(proof),'qualification_selected.mat'));
old=cell(1,numel(stage.views));staged=old;
for k=1:numel(stage.views)
 view=stage.views{k};staged{k}=view.dataset_stage;verify(staged{k});assert(bound(stageOwner,staged{k}));
 assert(strcmp(fileName(staged{k}.path),view.file)&&strcmp(view.file,fileName(view.file)));
 old{k}=id(V3Path_v3(fullfile(P,view.file)));assert(any(cellfun(@(v)isequal(v,old{k}),stage.source_manifest)));
 at=catalogIndex(catalog,view.file,P);entry=catalog.datasets(at);
 assert(strcmp(entry.dataset_sha256,staged{k}.sha256)&&entry.solution_count==view.point_count&& ...
  entry.ordinary_edge_count==view.ordinary_edge_count&&entry.component_count==view.ordinary_component_count&& ...
  strcmp(proofPath(entry,P),proof)&& ...
  strcmp(entry.proof_sidecar.sha256,stage.qualification_source.sha256));
end
oldCatalog=id(V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')));oldReadme=id(V3Path_v3(fullfile(P,'README.md')));
replaced=[old,{oldReadme,oldCatalog}];candidates=[staged,{stage.README_candidate,stage.catalog_candidate}];
replacedPaths=cellfun(@(v)v.path,replaced,'UniformOutput',false);
methods=cellfun(@(n)id(which(n)),{mfilename,'V3Root_v3','V3Path_v3','EssentialBranchSolutionFile_v3', ...
 'ResolveNamedCatalog_v3','C1ScientificDigest_v3','RoundSHA256_v3'},'UniformOutput',false);
inputs=uniqueRefs([base,replaced,candidates,{stage.qualification_source},images, ...
 reshape(stage.source_manifest,1,[]),reshape(stage.methods,1,[]),reshape(gui.source_files,1,[]),methods]);
assert(equal(uniqueRefs(o.SourceFiles),inputs),'BranchPublish:Readset','Register all exact publication inputs and whole target-folder lease.');
for k=1:numel(inputs),c.check();verify(inputs{k});end
v2=fullfile(fileparts(r),'SLIP_Quadruped');p2=fullfile(r,'P2_Double_Flight_Phase_Continua');
assert(isfolder(p2));beforeV2=treeIdentity(v2,{},c);beforeP2=treeIdentity(p2,{},c);
beforeP1=treeIdentity(P,replacedPaths,c);z=load(o.V2Baseline.path,'inventory');baseline=z.inventory;
expected=cellfun(@(v)rmfield(v,{'hardlink_count','device_id','inode_id'}),baseline.files,'UniformOutput',false);
assert(equal(beforeV2.files,expected)&&equal(beforeV2.links,baseline.symbolic_links)&&equal(beforeV2.directories,baseline.directories), ...
 'BranchPublish:V2','Protected v2 differs from the complete original baseline.');
mkdir(o.OutputFolder);backupFolder=fullfile(o.OutputFolder,'rollback');mkdir(backupFolder);
backups=cell(size(replaced));pending=cell(size(replaced));
for k=1:numel(replaced)
 backups{k}=fullfile(backupFolder,sprintf('%02d_%s',k,fileName(replaced{k}.path)));
 assert(copyfile(replaced{k}.path,backups{k})&&sameContent(id(backups{k}),replaced{k}));
 pending{k}=[replaced{k}.path '.branch-candidate.pending'];assert(~isfile(pending{k}));
 assert(copyfile(candidates{k}.path,pending{k})&&sameContent(id(pending{k}),candidates{k}));
end
plan=struct('schema','essential-branch-candidate-exact-publication-plan-v1','stage',o.StageAudit,'stage_closed',o.StageClosed, ...
 'GUI',o.GUIAudit,'GUI_closed',o.GUIClosed,'old_files',{replaced},'candidate_files',{candidates}, ...
 'new_proof_source',stage.qualification_source,'proof_destination',proof,'visual_review',review, ...
 'owned_rollback_copies',{cellfun(@id,backups,'UniformOutput',false)},'pending_paths',{pending}, ...
 'protected_v2_baseline',o.V2Baseline,'full_v2_before',beforeV2,'full_P2_before',beforeP2, ...
 'unreplaced_P1_before',beforeP1,'read_index',o.ReadIndex,'new_admissions',0,'new_maps',0,'run_context',c.snapshot());
save(fullfile(o.OutputFolder,'publication_plan.mat'),'plan','-v7');
for k=1:2,z=load(fullfile(o.OutputFolder,'publication_plan.mat'),'plan');assert(equal(z.plan,plan));end
for k=1:numel(inputs),c.check();verify(inputs{k});end
createdSidecar=false;
try
 assert(~isfolder(sidecar)&&~isfile(sidecar));[created,message,messageID]=mkdir(sidecar);
 assert(created&&isempty(message)&&isempty(messageID));createdSidecar=true;
 assert(copyfile(stage.qualification_source.path,proof)&&sameContent(id(proof),stage.qualification_source));
 for k=1:numel(replaced)
  assert(movefile(pending{k},replaced{k}.path,'f'));assert(sameContent(id(replaced{k}.path),candidates{k}));
 end
 current=cell(size(old));
 for k=1:numel(old)
  current{k}=id(old{k}.path);expectedRecords=readAll(staged{k}.path,c);
  for pass=1:2,actual=readAll(current{k}.path,c);assert(equal(actual,expectedRecords));end
 end
 installed=jsondecode(fileread(oldCatalog.path));installed.folder=P;
 for k=1:numel(stage.views)
  [resolved,resolution]=ResolveNamedCatalog_v3(installed,['P1PartialNative' stage.views{k}.kind]);
  assert(resolution.is_unique&&numel(resolved)==1);
  at=catalogIndex(installed,stage.views{k}.file,P);entry=installed.datasets(at);
  assert(strcmp(RoundSHA256_v3(proofPath(entry,P)),entry.proof_sidecar.sha256));
 end
 afterV2=treeIdentity(v2,{},c);afterP2=treeIdentity(p2,{},c);
 % The new sidecar is the only newly created protected-directory member.
 afterP1=treeIdentity(P,[replacedPaths,{sidecar}],c);
 assert(equal(beforeV2,afterV2)&&equal(beforeP2,afterP2)&&equal(beforeP1,afterP1));
 for k=1:numel(inputs),if ~ismember(inputs{k}.path,replacedPaths),verify(inputs{k});end,end
 publication=struct('schema','essential-branch-candidate-exact-publication-audit-v1','published_to_P1',true, ...
  'current_datasets',{current},'current_catalog',id(oldCatalog.path),'current_README',id(oldReadme.path), ...
  'current_proof',id(proof),'stage_audit',o.StageAudit,'actual_stage_closed',o.StageClosed, ...
  'GUI_audit',o.GUIAudit,'actual_GUI_closed',o.GUIClosed,'visual_review',review, ...
  'publication_plan',id(fullfile(o.OutputFolder,'publication_plan.mat')),'full_v2_before',beforeV2,'full_v2_after',afterV2, ...
  'full_P2_before',beforeP2,'full_P2_after',afterP2,'unreplaced_P1_before',beforeP1,'unreplaced_P1_after',afterP1, ...
  'two_complete_native_readbacks_equal',true,'all_catalog_resolutions_and_proof_hashes_passed',true, ...
  'all_unreplaced_input_and_method_hashes_unchanged',true,'new_qualification_alias_or_edge_inferred',false, ...
  'source_files',{inputs},'methods',{methods},'new_admissions',0,'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
 file=fullfile(o.OutputFolder,'publication.mat');save(file,'publication','-v7');
 for pass=1:2,z=load(file,'publication');assert(equal(z.publication,publication));end
 auditFile=fullfile(sidecar,'publication_audit.mat');assert(copyfile(file,auditFile)&&sameContent(id(file),id(auditFile)));
 listing=dir(fullfile(o.OutputFolder,'**','*'));listing=listing(~[listing.isdir]);
 assert(sum([listing.bytes])+id(proof).bytes+id(auditFile).bytes+256*1024<=o.MaximumMetadataBytes, ...
  'BranchPublish:Cap','Publication and explicit future closure allocation must fit before backups are released.');
 for k=1:numel(inputs),if ~ismember(inputs{k}.path,replacedPaths),verify(inputs{k});end,end
 for k=1:numel(replaced),assert(sameContent(id(replaced{k}.path),candidates{k}));end
 assert(sameContent(id(proof),stage.qualification_source));
catch err
 % These exact backups were created by this invocation before any install.
 for k=1:numel(replaced),assert(sameContent(id(backups{k}),replaced{k}));assert(copyfile(backups{k},replaced{k}.path,'f'));verify(replaced{k});end
 for k=1:numel(pending),if isfile(pending{k}),delete(pending{k});end,end
 if createdSidecar
  listing=dir(sidecar);listing=listing(~ismember({listing.name},{'.','..'}));
  assert(all(~[listing.isdir])&&all(ismember({listing.name},{'qualification_selected.mat','publication_audit.mat'})), ...
   'BranchPublish:UnexpectedRollbackMember','Restore old targets but retain an unexpected sidecar member for review.');
  for k=1:numel(listing)
   owned=fullfile(sidecar,listing(k).name);assert(~java.nio.file.Files.isSymbolicLink(java.io.File(owned).toPath()));
   expected=stage.qualification_source;if strcmp(listing(k).name,'publication_audit.mat'),expected=id(fullfile(o.OutputFolder,'publication.mat'));end
   assert(sameContent(id(owned),expected));delete(owned);
  end
  rmdir(sidecar);
 end
 rethrow(err)
end
% All scientific reads and postguards passed. Remove only owned rollback copies.
for k=1:numel(backups),assert(sameContent(id(backups{k}),replaced{k}));delete(backups{k});end
remaining=dir(backupFolder);assert(all(ismember({remaining.name},{'.','..'})));
rmdir(backupFolder);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('ESSENTIAL_BRANCH_CANDIDATE_PUBLISHED datasets%d twoNativeReads2 V2P2protected1 maps0ODE0\n',numel(current));
end
function rows=readAll(file,c)
ix=EssentialBranchSolutionFile_v3.index(file);[a,b,m]=EssentialBranchSolutionFile_v3.loadSolutions(file,(1:numel(ix.points)).');rows=cell(numel(ix.points),1);
for k=1:numel(rows),c.check();rows{k}=EssentialBranchSolutionFile_v3.project(a{k},b{k},m{k},ix.points{k}.provenance);end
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
function yes=goodZero(v),yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&&v.run_context.map_attempts==0&&v.run_context.map_unfinished==0;end
function yes=bound(v,s),yes=any(cellfun(@(x)isequal(x,s),v.result_sources));end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function yes=sameContent(a,b),yes=strcmp(a.sha256,b.sha256)&&a.bytes==b.bytes;end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(isequal(id(v.path),v),'BranchPublish:Changed','An exact publication source or method changed.');end
function n=fileName(p),[~,a,b]=fileparts(p);n=[a b];end
function at=catalogIndex(catalog,file,P)
target=canonical(V3Path_v3(fullfile(P,file)));paths=cell(1,numel(catalog.datasets));
for k=1:numel(paths)
 e=catalog.datasets(k);base=P;if isfield(e,'file_scope')&&strcmp(e.file_scope,'v3-root'),base=V3Root_v3();end
 p=e.file;if ~java.io.File(p).isAbsolute(),p=fullfile(base,p);end;paths{k}=canonical(V3Path_v3(p));
end
at=find(strcmp(paths,target));assert(isscalar(at),'BranchPublish:CatalogPath','Require one catalog entry for the current physical dataset.');
end
function path=proofPath(entry,P)
q=entry.proof_sidecar;base=P;
if isfield(q,'path_anchor')
 if strcmp(q.path_anchor,'v3-root'),base=V3Root_v3();
 elseif strcmp(q.path_anchor,'catalog_directory'),base=fileparts(V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')));
 else,error('BranchPublish:ProofAnchor','Unknown proof path anchor.');end
end
path=q.file;if ~java.io.File(path).isAbsolute(),path=fullfile(base,path);end;path=canonical(V3Path_v3(path));
end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(order);out={};for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(isequal(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end;end
