function output=StageScientificCollectionBranchAppend_v3(o)
% Stage isolated audited source occurrences and their explicitly earned graph.
% Source qualification, numerical work, visual review and installation are
% separate operations. The source prefix and all typed observations survive.
r=V3Root_v3();methods=methodEpoch();
if strcmp(o.Action,'methods'),output=struct('sources',{methods});return,end
assert(strcmp(o.Action,'stage'));c=o.RunContext;c.check();sourceControls=leftEndpointControls();
required={'Action';'RunContext';'CarrierPublication';'CarrierClosed';'CurrentViews';'CurrentProof';'CatalogSource';'README'; ...
 'Components';'ExpectedSummary';'ProofRelativePath';'ScopeText';'READMEReplacements';'READMEAppendix'; ...
 'OutputFolder';'MaximumProofBytes';'MaximumDatasetBytes';'SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required))&&o.MaximumProofBytes==16*1024^2&&o.MaximumDatasetBytes==8*1024^2&& ...
 ~isfolder(o.OutputFolder)&&iscell(o.CurrentViews)&&numel(o.CurrentViews)>=1&&iscell(o.Components)&&~isempty(o.Components));
P=fullfile(r,'P1_Single_Flight_Phase_Continua');
assert(startsWith(canonical(o.OutputFolder),[canonical(fullfile(r,'Research_v3','PKBounding','Campaign_36h_20261108','Publication')) filesep]));
proofTarget=canonical(fullfile(P,o.ProofRelativePath));
assert(startsWith(proofTarget,[fullfile(P,'Bifurcation_Audits') filesep])&&strcmp(fileName(proofTarget),'qualification_selected.mat')&& ...
 ~isfolder(fileparts(proofTarget))&&ischar(o.ScopeText)&&isrow(o.ScopeText)&&~isempty(o.ScopeText));
base={o.CarrierPublication,o.CarrierClosed,o.CurrentProof,o.CatalogSource,o.README};verifyAll(base,c);
carrier=readOne(o.CarrierPublication,'publication',16*1024^2);owner=readOne(o.CarrierClosed,'closed',16*1024^2);
assert(goodZero(owner)&&bound(owner,o.CarrierPublication)&&bound(owner,carrier.dataset)&& ...
 strcmp(carrier.schema,'independently-audited-scientific-collection-NONEDGE-carrier-v1')&&carrier.carrier_edges==0&& ...
 carrier.all_stored_nine_gates_and_two_fines_preserved&&carrier.two_complete_native_readbacks_equal&& ...
 carrier.all_actual_source_and_method_guards_unchanged&&~carrier.new_admission_alias_edge_or_family_identity_claimed&& ...
 strcmp(carrier.run_context.identity,owner.run_context.identity));
exportAt=find(cellfun(@(v)endsWith(v.path,[filesep 'ExportScientificCollectionCarrier_v3.m']),carrier.methods));
assert(isscalar(exportAt)&&equal(owner.helper_source,carrier.methods{exportAt}));
verify(carrier.dataset);verify(carrier.scientific_core);core=readOne(carrier.scientific_core,'capsule',1536*1024^2);
assert(strcmp(core.schema,'declared-whole-source-scientific-collection-v1')&&equal(core.relations,carrier.relations_retained_separately));
n=carrier.point_count;assert(n>=1&&numel(carrier.receipts)==n&&numel(core.occurrences)==n);
keys=cellfun(@(v)v.collection_occurrence_key,carrier.receipts,'UniformOutput',false);
assert(numel(unique(keys))==n);componentIDs=cell(1,n);orders=zeros(1,n);used=false(1,n);
for k=1:numel(o.Components)
 component=o.Components{k};assert(isequal(sort(fieldnames(component)),sort({'id';'label';'occurrence_keys';'primitive_flight_count'}))&& ...
 ischar(component.id)&&isrow(component.id)&&~isempty(component.id)&&iscell(component.occurrence_keys)&&~isempty(component.occurrence_keys)&& ...
 isnumeric(component.primitive_flight_count)&&isscalar(component.primitive_flight_count)&&isfinite(component.primitive_flight_count)&& ...
 component.primitive_flight_count>=1&&component.primitive_flight_count==fix(component.primitive_flight_count));
 for j=1:numel(component.occurrence_keys)
  at=find(strcmp(keys,component.occurrence_keys{j}));assert(isscalar(at)&&~used(at));used(at)=true;componentIDs{at}=component.id;orders(at)=j;
  receipt=carrier.receipts{at};literal=receipt.stored_qualification;
  decision=receipt.stored_admission_decision;
  assert(isequal(decision.accepted,true)&&isequal(decision.literal_selected_qualification_accepted,true)&& ...
   ~decision.original_payload_modified&&~decision.new_admission_or_qualification_performed&& ...
   literal.qualified&&strcmp(literal.native_label,component.label)&&numel(receipt.fine_receipts)==2&& ...
   all(cellfun(@(v)v.stored_passed&&strcmp(v.stored_label,component.label)&&v.stored_primitive_flight_count==component.primitive_flight_count,receipt.fine_receipts)));
  occ=find(cellfun(@(v)strcmp(v.key,keys{at}),core.occurrences));assert(isscalar(occ));
  evidence=core.occurrences{occ}.literal_relation_receipts;
  assert(evidence.source_qualification_record_is_explicit_selected_plain_fields&& ...
   equal(literal,evidence.source_qualification_record)&&strcmp(C1ScientificDigest_v3(literal),evidence.source_qualification_record_C1));
 end
end
assert(all(used)&&numel(unique(cellfun(@(v)v.id,o.Components,'UniformOutput',false)))==numel(o.Components));
edges=repmat(struct('from',0,'to',0,'provenance',struct()),1,numel(core.relations));
for k=1:numel(core.relations)
 e=core.relations{k};a=find(strcmp(keys,e.left_occurrence_key));b=find(strcmp(keys,e.right_occurrence_key));
 assert(isscalar(a)&&isscalar(b)&&a<b&&strcmp(componentIDs{a},componentIDs{b})&&orders(b)==orders(a)+1&& ...
  e.adjacency.passed&&e.section_check.compatible&&e.cohort_chart_compatible&&numel(e.fine_hyperplane_checks)==2&& ...
  all(cellfun(@(v)v.passed,e.fine_hyperplane_checks))&&~e.new_edge_qualification_performed);
 assert(isfield(e,'ordinary_adjacent_edge_qualified')&&isequal(e.ordinary_adjacent_edge_qualified,true));
at=find(cellfun(@(v)strcmp(v.key,keys{b}),core.occurrences));assert(isscalar(at));occ=core.occurrences{at};
sourceRow=coreSource(core,occ.result_key);sourceOwner=coreSource(core,occ.owner_key);actual=sourceRow.selected_payload.result;
 leftAt=find(cellfun(@(v)strcmp(v.key,keys{a}),core.occurrences));assert(isscalar(leftAt));leftOcc=core.occurrences{leftAt};
 leftResult=coreSource(core,leftOcc.result_key);leftPrimary=coreSource(core,leftOcc.primary_key);leftOwner=coreSource(core,leftOcc.owner_key);
 rightPrimary=coreSource(core,occ.primary_key);
 assert(strcmp(leftPrimary.custody.kind,'actual-closed-manifest')&&strcmp(rightPrimary.custody.kind,'actual-closed-manifest'));
 bindLeftEndpoint(leftResult.selected_payload.result,actual,leftResult.source,leftPrimary.source,leftOwner.source,sourceOwner.source, ...
  leftPrimary.custody.authority_source,rightPrimary.custody.authority_source);

assert(historySame(e.actual_result_source,sourceRow.source)&&historySame(e.actual_owner_source,sourceOwner.source)&& ...
 isequal(actual.ordinary_adjacent_edge_qualified,true)&&equal(e.fine_hyperplane_checks,actual.fine_hyperplane_checks));
if isfield(actual,'schema')&&strcmp(actual.schema,'accepted-bounding-PAL-return-two-fine-completion-v1')
 assert(equal(e.adjacency,actual.literal_original_adjacency)&&equal(e.section_check,actual.parent_section_check)&& ...
  equal(e.cohort_chart_compatible,actual.parent_cohort_chart_compatible));
else
 assert(equal(e.adjacency,actual.adjacency)&&equal(e.section_check,actual.section_check)&& ...
  equal(e.cohort_chart_compatible,actual.cohort_chart_compatible));
end

 edges(k)=struct('from',a,'to',b,'provenance',struct('kind','historical_physical_edge', ...
  'source_reference',reference(carrier.dataset),'source_from',a,'source_to',b, ...
  'receipt_reference',reference(carrier.scientific_core),'receipt_availability','current'));
end
for k=1:numel(o.CurrentViews),assert(isequal(sort(fieldnames(o.CurrentViews{k})),sort({'source';'file';'kind'})));end
oldFiles=cellfun(@(v)v.source,o.CurrentViews,'UniformOutput',false);
for k=1:numel(oldFiles),assert(strcmp(oldFiles{k}.path,V3Path_v3(fullfile(P,o.CurrentViews{k}.file))));end
sources=uniqueRefs([base,oldFiles,{carrier.dataset,carrier.scientific_core},methods]);
assert(equal(uniqueRefs(o.SourceFiles),sources),'BranchAppendStage:Readset','Register every exact current source and method.');verifyAll(sources,c);
historical=readOne(o.CurrentProof,'publication',16*1024^2);catalog=jsondecode(fileread(o.CatalogSource.path));
old=EssentialBranchSolutionFile_v3.index(oldFiles{1}.path);oldCount=numel(old.points);
assert(strcmp(o.CurrentViews{1}.kind,'B1graph')&&historical.current_point_count==oldCount&& ...
 historical.current_ordinary_edge_count==numel(old.edges)&&historical.current_ordinary_component_count==components(old)&& ...
 historical.current_typed_PK_link_count==numel(historical.typed_PK_links_unchanged));
for k=1:numel(oldFiles)
 q=o.CurrentViews{k};at=catalogIndex(catalog,q.file,P);entry=catalog.datasets(at);
 assert(strcmp(entry.dataset_sha256,q.source.sha256)&&strcmp(entry.proof_sidecar.sha256,o.CurrentProof.sha256)&& ...
  strcmp(proofPath(entry,P),o.CurrentProof.path));
end
mkdir(o.OutputFolder);native=fullfile(o.OutputFolder,'native');mkdir(native);master=fullfile(native,o.CurrentViews{1}.file);
appended=AppendEssentialBranchGraph_v3(struct('RunContext',c,'Source',oldFiles{1},'Carrier',carrier.dataset, ...
 'CarrierIndices',1:n,'ComponentIDs',{componentIDs},'Orders',orders,'Edges',edges, ...
 'ProofSources',{{carrier.scientific_core,o.CarrierPublication}},'OutputFile',master,'MaximumBytes',o.MaximumDatasetBytes, ...
 'DisplayName','Partial source-qualified native graph with separate earned components'));
current=EssentialBranchSolutionFile_v3.index(master);summary=o.ExpectedSummary;
assert(isequal(sort(fieldnames(summary)),sort({'point_count';'ordinary_edge_count';'ordinary_component_count';'typed_PK_link_count';'views'}))&&numel(summary.views)==numel(o.CurrentViews));
assert(numel(current.points)==oldCount+n&&numel(current.edges)==numel(old.edges)+numel(edges)&& ...
 numel(current.points)==summary.point_count&&numel(current.edges)==summary.ordinary_edge_count&&components(current)==summary.ordinary_component_count&& ...
 summary.typed_PK_link_count==historical.current_typed_PK_link_count&& ...
 equal(current.metadata.record_equalities,old.metadata.record_equalities)&&equal(current.metadata.qualified_aliases,old.metadata.qualified_aliases)&& ...
 equal(current.metadata.numerical_seams,old.metadata.numerical_seams));
records=readRecords(master,current,c);views=cell(numel(o.CurrentViews),1);viewAudits=views;
for k=1:numel(o.CurrentViews)
 q=o.CurrentViews{k};file=fullfile(native,q.file);selected=(1:numel(current.points)).';
 if k>1
  selected=find(cellfun(@(v)strcmp(v.metadata.classification,q.kind),current.points));
  if ~any(cellfun(@(v)strcmp(v.stored_qualification.native_label,q.kind),carrier.receipts))
   assert(copyfile(q.source.path,file)&&strcmp(RoundSHA256_v3(file),q.source.sha256));viewAudits{k}=struct('byte_identical_to_original',true);
  else
   viewAudits{k}=WriteEssentialBranchView_v3(struct('RunContext',c,'Source',id(master),'Indices',selected,'OutputFile',file, ...
    'MaximumBytes',o.MaximumDatasetBytes,'DisplayName',['Partial native ' q.kind ' induced view']));
  end
 end
 ix=EssentialBranchSolutionFile_v3.index(file);expected=summary.views{k};
 assert(strcmp(expected.kind,q.kind)&&numel(ix.points)==numel(selected)&&numel(ix.points)==expected.point_count&& ...
  numel(ix.edges)==expected.ordinary_edge_count&&components(ix)==expected.ordinary_component_count);
 actual=records;if k>1,actual=readRecords(file,ix,c);end
 for j=1:numel(selected)
  a=actual{j};b=records{selected(j)};assert(equal(a.orbit,b.orbit)&&equal(a.report,b.report)&& ...
   equal(a.method,b.method)&&equal(a.policy,b.policy)&&strcmp(a.native_id,b.native_id));
 end
 views{k}=struct('file',q.file,'kind',q.kind,'dataset_stage',id(file),'master_indices',selected,'current_dataset_sha256',RoundSHA256_v3(file), ...
  'point_count',expected.point_count,'ordinary_edge_count',expected.ordinary_edge_count,'ordinary_component_count',expected.ordinary_component_count);
end
physicalEdges=zeros(numel(current.edges),2);for k=1:numel(current.edges),physicalEdges(k,:)=[current.edges{k}.from,current.edges{k}.to];end
publication=struct('schema','partial-P1-audited-scientific-occurrence-append-v1','current_point_count',numel(current.points), ...
 'current_ordinary_edge_count',numel(current.edges),'current_ordinary_component_count',components(current), ...
 'current_typed_PK_link_count',summary.typed_PK_link_count,'current_views',{views},'current_ordinary_edges',physicalEdges, ...
 'current_component_map',conncomp(graph(cellfun(@(v)v.from,current.edges),cellfun(@(v)v.to,current.edges),[],numel(current.points))).', ...
 'typed_PK_links_unchanged',{historical.typed_PK_links_unchanged}, ...
 'historical_prefix',struct('retained_external_proof',o.CurrentProof,'current_master_indices',(1:oldCount).', ...
 'record_projection_digests',old.record_projection_digests,'old_scope_is_historical',true), ...
 'new_master_indices',(oldCount+(1:n)).','new_qualified_carrier',carrier.dataset,'D_scientific_core',carrier.scientific_core, ...
 'D_carrier_publication',o.CarrierPublication,'D_actual_export_closed',o.CarrierClosed, ...
 'new_source_qualification_receipts',{carrier.receipts},'earned_internal_edge_observations',{core.relations}, ...
 'storage_rebasing',{appended.rebasing},'induced_view_audits',{viewAudits},'left_endpoint_source_controls',sourceControls, ...
 'old_projections_and_earned_edges_unchanged',true,'source_to_fresh_base_alias_or_edge_inferred',false, ...
 'new_admissions',0,'new_maps',0,'new_ODE',0,'source_manifest',{sources},'methods',{methods},'partial',true,'scope',o.ScopeText,'run_context',c.snapshot());
proof=fullfile(o.OutputFolder,'qualification_selected.mat');save(proof,'publication','-v7');assert(id(proof).bytes<=o.MaximumProofBytes);
for pass=1:2,z=load(proof,'publication');assert(equal(z.publication,publication));end
for k=1:numel(views)
 at=catalogIndex(catalog,views{k}.file,P);entry=catalog.datasets(at);
 entry.solution_count=views{k}.point_count;entry.ordinary_edge_count=views{k}.ordinary_edge_count;entry.component_count=views{k}.ordinary_component_count;
 entry.dataset_sha256=views{k}.current_dataset_sha256;entry.note=o.ScopeText;
 entry.proof_sidecar=struct('file',strrep(fullfile('P1_Single_Flight_Phase_Continua',o.ProofRelativePath),filesep,'/'),'sha256',RoundSHA256_v3(proof),'path_anchor','v3-root');catalog.datasets(at)=entry;
end
catalog.updated_utc=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss'Z'"));
catFile=fullfile(o.OutputFolder,'Branch_Catalog_candidate_v3.json');write(catFile,jsonencode(catalog,PrettyPrint=true));
text=fileread(o.README.path);assert(iscell(o.READMEReplacements)&&size(o.READMEReplacements,2)==2);
for k=1:size(o.READMEReplacements,1),assert(contains(text,o.READMEReplacements{k,1}));text=strrep(text,o.READMEReplacements{k,1},o.READMEReplacements{k,2});end
assert(ischar(o.READMEAppendix));text=[strtrim(text) newline newline o.READMEAppendix newline];readme=fullfile(o.OutputFolder,'README_candidate.md');write(readme,text);
verifyAll(sources,c);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
output=struct('schema','scientific-source-essential-branch-append-candidate-audit-v1','passed',true,'published_to_P1',false, ...
 'views',{views},'master_append',appended,'left_endpoint_source_controls',sourceControls,'qualification_source',id(proof),'catalog_candidate',id(catFile),'README_candidate',id(readme), ...
 'native_folder',native,'source_manifest',{sources},'methods',{methods},'GUI_QA_completed',false,'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
file=fullfile(o.OutputFolder,'stage_audit.mat');save(file,'output','-v7');assert(id(file).bytes<=o.MaximumProofBytes);
for pass=1:2,z=load(file,'output');assert(equal(z.output,output));end
fprintf('SCIENTIFIC_BRANCH_APPEND_STAGE_GREEN points%d edges%d components%d P1writes0\n',numel(current.points),numel(current.edges),components(current));
end
function bindLeftEndpoint(left,right,leftResult,leftPrimary,leftResultOwner,rightResultOwner,leftPrimaryOwner,rightPrimaryOwner)
assert(isfield(left,'engine_point_index')&&isfield(right,'engine_point_index')&& ...
 isnumeric(left.engine_point_index)&&isscalar(left.engine_point_index)&&isfinite(left.engine_point_index)&& ...
 left.engine_point_index>=1&&left.engine_point_index==fix(left.engine_point_index)&& ...
 isnumeric(right.engine_point_index)&&isscalar(right.engine_point_index)&&right.engine_point_index==left.engine_point_index+1, ...
 'BranchAppendStage:LeftEndpoint','An earned adjacent edge must name the actual immediately preceding engine point.');
if isfield(right,'schema')&&strcmp(right.schema,'accepted-bounding-PAL-return-two-fine-completion-v1')
 assert(historySame(right.parent_result,leftResult)&&historySame(right.parent_primary,leftPrimary)&& ...
  historySame(right.accepted_owner,leftPrimaryOwner)&&historySame(right.accepted_owner,rightPrimaryOwner), ...
  'BranchAppendStage:LeftEndpoint','A fine completion must name this exact parent result/primary and original PSS owner.');
else
 assert(historySame(leftResultOwner,rightResultOwner)&&historySame(leftPrimaryOwner,rightPrimaryOwner)&& ...
  historySame(rightResultOwner,rightPrimaryOwner), ...
  'BranchAppendStage:LeftEndpoint','Ordinary PAL neighbors must share their actual physical producer.');
end
end
function controls=leftEndpointControls()
ref=@(p,h)struct('path',['/metadata-only-controls/' p],'sha256',repmat(h,1,64),'bytes',1);
result=ref('parent-result.mat','a');primary=ref('parent-primary.mat','b');owner=ref('physical-owner.mat','c');fineOwner=ref('fine-owner.mat','d');
left=struct('engine_point_index',4);right=struct('engine_point_index',5);
bindLeftEndpoint(left,right,result,primary,owner,owner,owner,owner);
completion=struct('schema','accepted-bounding-PAL-return-two-fine-completion-v1','engine_point_index',5, ...
 'parent_result',result,'parent_primary',primary,'accepted_owner',owner);
bindLeftEndpoint(left,completion,result,primary,owner,fineOwner,owner,owner);reds=0;
badLeft=left;badLeft.engine_point_index=3;
refuse(@()bindLeftEndpoint(badLeft,right,result,primary,owner,owner,owner,owner));reds=reds+1;
refuse(@()bindLeftEndpoint(left,right,result,primary,owner,fineOwner,owner,owner));reds=reds+1;
refuse(@()bindLeftEndpoint(left,right,result,primary,owner,owner,owner,fineOwner));reds=reds+1;
bad=completion;bad.parent_result=primary;refuse(@()bindLeftEndpoint(left,bad,result,primary,owner,fineOwner,owner,owner));reds=reds+1;
bad=completion;bad.parent_primary=result;refuse(@()bindLeftEndpoint(left,bad,result,primary,owner,fineOwner,owner,owner));reds=reds+1;
bad=completion;bad.accepted_owner=fineOwner;refuse(@()bindLeftEndpoint(left,bad,result,primary,owner,fineOwner,owner,owner));reds=reds+1;
controls=struct('passed',true,'ordinary_same_owner_consecutive_indices_checked',true, ...
 'completion_exact_parent_result_primary_and_PSS_owner_checked',true,'negative_control_count',reds,'new_scientific_edge_claimed',false);
end
function refuse(action),caught=false;try,action();catch err,caught=strcmp(err.identifier,'BranchAppendStage:LeftEndpoint');end;assert(caught);end
function row=coreSource(core,key),at=find(cellfun(@(v)strcmp(v.key,key),core.sources));assert(isscalar(at));row=core.sources{at};end
function yes=historySame(a,b),yes=strcmp(a.path,b.path)&&strcmp(a.sha256,b.sha256);if isfield(a,'bytes'),yes=yes&&a.bytes==b.bytes;end,end
function n=components(ix),n=numel(unique(conncomp(graph(cellfun(@(v)v.from,ix.edges),cellfun(@(v)v.to,ix.edges),[],numel(ix.points)))));end
function records=readRecords(file,ix,c),[a,b,m]=EssentialBranchSolutionFile_v3.loadSolutions(file,(1:numel(ix.points)).');records=cell(numel(ix.points),1);for k=1:numel(records),c.check();records{k}=EssentialBranchSolutionFile_v3.project(a{k},b{k},m{k},ix.points{k}.provenance);end,end
function x=readOne(ref,name,cap),verify(ref);h=whos('-file',ref.path);at=find(strcmp({h.name},name));assert(isscalar(at)&&h(at).bytes<=cap);z=load(ref.path,name);x=z.(name);verify(ref);end
function yes=goodZero(v),yes=v.result_manifest_complete&&v.helper_source_unchanged&&v.shared_core_epoch_unchanged&&isempty(fieldnames(v.failure))&&v.run_context.map_attempts==0&&v.run_context.map_unfinished==0;end
function yes=bound(v,s),yes=any(cellfun(@(x)equal(x,s),v.result_sources));end
function v=reference(s),v=struct('file',s.path,'sha256',s.sha256);end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function n=fileName(p),[~,n,e]=fileparts(p);n=[n e];end
function at=catalogIndex(catalog,file,P)
target=canonical(V3Path_v3(fullfile(P,file)));paths=cell(1,numel(catalog.datasets));
for k=1:numel(paths)
 e=catalog.datasets(k);base=P;if isfield(e,'file_scope')&&strcmp(e.file_scope,'v3-root'),base=V3Root_v3();end
 path=e.file;if ~java.io.File(path).isAbsolute(),path=fullfile(base,path);end;paths{k}=canonical(V3Path_v3(path));
end
at=find(strcmp(paths,target));assert(isscalar(at),'BranchAppendStage:CatalogPath','Require one catalog entry for the current physical dataset.');
end
function path=proofPath(entry,P)
q=entry.proof_sidecar;base=P;
if isfield(q,'path_anchor')
 if strcmp(q.path_anchor,'v3-root'),base=V3Root_v3();
 elseif strcmp(q.path_anchor,'catalog_directory'),base=fileparts(V3Path_v3(fullfile(P,'Branch_Catalog_v3.json')));
 else,error('BranchAppendStage:ProofAnchor','Unknown proof path anchor.');end
end
path=q.file;if ~java.io.File(path).isAbsolute(),path=fullfile(base,path);end;path=canonical(V3Path_v3(path));
end
function v=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(equal(id(v.path),v),'BranchAppendStage:Changed','An exact input changed.');end
function verifyAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=reshape(order,1,[]),v=refs{k};if ~isempty(out)&&strcmp(v.path,out{end}.path),assert(equal(v,out{end}));else,out{end+1}=v;end,end,end
function write(file,text),assert(~isfile(file));f=fopen(file,'w');assert(f>=0);guard=onCleanup(@()fclose(f));fprintf(f,'%s\n',text);end
function methods=methodEpoch(),names={mfilename,'ExportScientificCollectionCarrier_v3','AppendEssentialBranchGraph_v3','WriteEssentialBranchView_v3', ...
 'EssentialBranchSolutionFile_v3','C1ScientificDigest_v3','RoundSHA256_v3','OrbitContentIdentity_v3', ...
 'HybridOrbit_v3','RecordedReturnPolicy_v3','QuadrupedSchema_v3','V3Root_v3','V3AddPaths_v3','V3Path_v3'};methods=cellfun(@(n)id(which(n)),names,'UniformOutput',false);end
