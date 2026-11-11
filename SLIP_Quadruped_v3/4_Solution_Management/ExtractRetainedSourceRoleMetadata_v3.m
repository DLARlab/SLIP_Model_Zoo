function audit=ExtractRetainedSourceRoleMetadata_v3(o)
% Read three named retained containers; select source metadata, never science.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);
methods=uniqueRefs(cellfun(@(n)id(which(n)),{mfilename,'V3Root_v3','V3AddPaths_v3', ...
 'RoundSHA256_v3','C1ScientificDigest_v3','NumericalRunContext_v3','ArtifactOutputPath_v3'},'UniformOutput',false));
if strcmp(o.Action,'methods'),audit=struct('sources',{methods},'candidate_payloads_loaded',0);return,end
c=o.RunContext;c.check();assert(strcmp(o.Action,'extract')&& ...
 isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'DeclarationSource';'SourceFiles';'OutputID'})));
verify(o.DeclarationSource);decl=jsondecode(fileread(o.DeclarationSource.path));
assert(strcmp(decl.schema,'finite-three-retained-core-source-metadata-declarations-v1')&&numel(decl.cores)==3);
defs=reshape(num2cell(decl.cores),1,[]);support=reshape(num2cell(decl.support_sources),1,[]);
inputs=uniqueRefs([{o.DeclarationSource},cellfun(@(v)v.source,defs,'UniformOutput',false),support,methods]);
assert(equal(inputs,uniqueRefs(o.SourceFiles)));postguard(inputs,c);
assert(any(cellfun(@(v)isequal(v,decl.candidate_declaration),support)));
candidateDecl=jsondecode(fileread(decl.candidate_declaration.path));
assert(strcmp(candidateDecl.schema,'finite-large-NO-candidates-and-retained-authority-reference-index-declarations-v1')&& ...
 candidateDecl.candidate_count==31&&candidateDecl.candidate_named_bytes==6369298430);
candidates=reshape(num2cell(candidateDecl.candidates),1,[]);
[matFile,layout]=ArtifactOutputPath_v3('audits',o.OutputID,'source_roles','mat');
[jsonFile,~]=ArtifactOutputPath_v3('audits',o.OutputID,'source_roles','json');
audit=struct('schema','finite-three-retained-core-declared-source-metadata-extraction-v1', ...
 'declaration_source',o.DeclarationSource,'core_rows',{cell(1,3)},'layout',layout,'method_sources',{methods}, ...
 'previous_single_core_READ_limit_bytes',64*1024^2,'single_core_READ_limits_bytes',[144 96 96]*1024^2, ...
 'maximum_aggregate_READ_bytes',336*1024^2,'READ_allocation_changed',true,'READ_estimate_is_WHOS_not_RSS',true, ...
 'whole_core_scientific_payload_or_class_census_performed',false,'candidate_payloads_loaded',0, ...
 'source_identity_mentions_are_not_coverage_or_retirement_certificates',true,'new_maps',0,'new_ODE',0);
store(matFile,jsonFile,audit,c);aggregate=0;
expectedSHA={'85907956b8d0193cabe44d529ff1a9c0b2569b6ba6a733f4f7758208c93a661d', ...
 '2f064c77ffc6e74ba6a0df4f5b79ad5ba220d8d62570cceb01078e37670fbc14', ...
 '00b0c21e0d8cad2563cb41d709c1d4630b3d378e39ce760b2d78e032e97cc5aa'};
expectedDecoded=[139154522 83721361 83631646];
for at=1:3
 c.check();ref=defs{at}.source;assert(strcmp(ref.sha256,expectedSHA{at})&&defs{at}.observed_decoded_bytes==expectedDecoded(at));
 row=struct('source',ref,'profile',defs{at}.profile,'whole_core_loaded',false,'declared_metadata_extraction_completed',false, ...
  'scientific_payloads_intentionally_not_selected',true,'selected_metadata',struct(),'exact_candidate_mentions',{{}},'failure',struct());
 try
  [header,headerMessages]=warnRead(ref,'header');row.native_header=header;row.literal_WHOS_messages=headerMessages;
  assert(isempty(headerMessages)&&isscalar(header)&&strcmp(header.name,'core')&&strcmp(header.class,'struct')&& ...
   isequal(header.size,[1 1])&&header.bytes==expectedDecoded(at)&&header.bytes<=audit.single_core_READ_limits_bytes(at)&& ...
   aggregate+header.bytes<=audit.maximum_aggregate_READ_bytes,'SourceRoleMetadata:ReadCapacity','The explicit finite READ allocation is binding.');
  aggregate=aggregate+header.bytes;[loaded,messages]=warnRead(ref,'load');row.whole_core_loaded=true;row.literal_load_messages=messages;
  assert(isempty(messages),'SourceRoleMetadata:LoadMessages','Preserve literal load messages and originals on refusal.');
  core=loaded.core;assert(strcmp(builtin('class',core),'struct')&&builtin('numel',core)==1);clear loaded;
  row.original_core_field_order=fieldnames(core);row.literal_top_scalar_metadata=scalarContext(core);
  selected=selectProfile(core,at,c);clear core;
  [mentions,nodes]=selectedMentions(selected,candidates,ref,c);row.selected_metadata=selected;
  row.selected_metadata_C1=C1ScientificDigest_v3(selected);row.selected_metadata_nodes=nodes;
  row.exact_candidate_mentions=mentions;row.declared_metadata_extraction_completed=true;
 catch err
  row.failure=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);clear loaded core;
  if strcmp(err.identifier,'NumericalRunContext_v3:Deadline'),audit.core_rows{at}=row;store(matFile,jsonFile,audit,c);rethrow(err),end
 end
 audit.core_rows{at}=row;audit.aggregate_reported_decoded_READ_bytes=aggregate;store(matFile,jsonFile,audit,c);verify(ref);
end
audit.all_three_declared_metadata_extractions_completed=all(cellfun(@(v)v.declared_metadata_extraction_completed,audit.core_rows));
audit.total_exact_candidate_mentions=sum(cellfun(@(v)numel(v.exact_candidate_mentions),audit.core_rows));
audit.no_global_coverage_or_absence_inference=true;postguard(inputs,c);audit.all_source_and_method_postguards_passed=true;
audit.run_context=c.snapshot();
store(matFile,jsonFile,audit,c);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
end
function selected=selectProfile(core,profile,c)
selected=struct('schema',core.schema,'literal_core_scalar_metadata',scalarContext(core));
if profile==1
 assert(strcmp(core.schema,'covered-PAL-and-mean-final-outcomes-with-explicit-classifier-and-same-root-copy-selection-v2')&& ...
  iscell(core.outcomes)&&numel(core.outcomes)==179&&isempty(core.unknown_core_HOLD)&&numel(core.selected_storage.per_outcome_checks)==179);
 selected.original_selected_source=identity(core.selected_storage.source);selected.policy_resolution_source=identity(core.selected_storage.policy_resolution_source);
 selected.literal_selection_contract=core.selected_storage.selection_contract;selected.literal_owner_journal_contract=core.selected_storage.owner_journals;
 selected.selected_storage_scalar_metadata=scalarContext(core.selected_storage);selected.outcomes=cell(size(core.outcomes));
 for k=1:179
  c.check();v=core.outcomes{k};check=core.selected_storage.per_outcome_checks{k};
  assert(same(identity(v.source),identity(check.source)));
  selected.outcomes{k}=struct('original_member_path',sprintf('core.outcomes{%d}',k),'source',identity(v.source), ...
   'literal_row_field_order',{fieldnames(v)},'literal_scalar_metadata',scalarContext(v), ...
   'original_selected_outcome_check_scalar_metadata',scalarContext(check), ...
   'physical_record_report_resolved_stage_payload_not_selected',true);
 end
 selected.intentionally_unselected_members={'outcomes{*}.record','outcomes{*}.report','outcomes{*}.failures', ...
  'outcomes{*}.resolved_failed_stage_core','selected_storage.diagnostic_field_dispositions','selected_storage.same_outcome_alias_operations'};
elseif profile==2
 assert(strcmp(core.schema,'old24-closed-public-pronk-complete-scientific-facts-v1')&&numel(core.source_manifest)==22&& ...
  numel(core.fine_attempts)==10&&numel(core.point_files)==10);
 selected.source_manifest=cellfun(@identity,core.source_manifest,'UniformOutput',false);
 selected.selection_contract=identity(core.selection_contract);selected.actual_role_intake=identity(core.actual_role_intake);
 selected.actual_intake_closed=identity(core.actual_intake_closed);selected.phase_actual_method_epoch=cellfun(@identity,core.phase_actual_method_epoch,'UniformOutput',false);
 selected.fine_attempts=cell(size(core.fine_attempts));selected.point_files=cell(size(core.point_files));
 for k=1:10
  c.check();v=core.fine_attempts{k};selected.fine_attempts{k}=struct('original_member_path',sprintf('core.fine_attempts{%d}',k), ...
   'source',identity(v.source),'literal_scalar_metadata',scalarContext(v),'literal_row_field_order',{fieldnames(v)});
  v=core.point_files{k};selected.point_files{k}=struct('original_member_path',sprintf('core.point_files{%d}',k), ...
   'source',identity(v.source),'literal_scalar_metadata',scalarContext(v),'literal_row_field_order',{fieldnames(v)}, ...
   'original_variable_names',{v.original_variable_names});
 end
 selected.intentionally_unselected_members={'phase_scientific_state','points','aggregate_solver_info','branch_scientific_header', ...
  'fine_attempts{*}.selected_payload','point_files{*}.packed_selected_payload','literal_actual_role_intake','literal_scientific_method_sources'};
else
 assert(profile==3&&strcmp(core.schema,'PK-known-PAL-selected-scientific-core-v3')&&numel(core.cards)==52&&numel(core.source_mapping)==52&& ...
  strcmp(core.storage_projection.schema,'PAL-classifier-and-exact-selected-copy-projection-v1'));
 selected.storage_projection_scalar_metadata=scalarContext(core.storage_projection);
 selected.original_projection_source=identity(core.storage_projection.source);
 selected.original_projection_native_QA=identity(core.storage_projection.source_native_QA);
 selected.original_dense_census_source=identity(core.storage_projection.full_source_dense_census);
 for name={'classifier_rule','duplicate_rule','scientific_loss_scope','historical_header_scope'}
  selected.(name{1})=core.storage_projection.(name{1});
 end
 selected.cards=cell(size(core.cards));selected.source_mapping=cell(size(core.source_mapping));
 for k=1:52
  c.check();v=core.cards{k};mapping=core.source_mapping{k};assert(same(identity(v.original_source),identity(mapping.original)));
  selected.cards{k}=struct('original_member_path',sprintf('core.cards{%d}',k),'original_source',identity(v.original_source), ...
   'literal_scalar_metadata',scalarContext(v),'literal_row_field_order',{fieldnames(v)},'literal_record_scalar_metadata',scalarContext(v.record));
  if isfield(v,'original_closed_owner'),selected.cards{k}.original_closed_owner=identity(v.original_closed_owner);end
  selected.source_mapping{k}=struct('original',identity(mapping.original),'literal_scalar_metadata',scalarContext(mapping), ...
   'literal_row_field_order',{fieldnames(mapping)});
 end
 selected.intentionally_unselected_members={'cards{*}.orbit','cards{*}.report','cards{*}.fine','cards{*}.record non-scalar members', ...
  'source_mapping{*}.full_additive_projection','new_in_memory_rows'};
end
end
function [mentions,nodes]=selectedMentions(selected,candidates,authority,c)
mentions={};nodes=0;stack={struct('value',{selected},'path','selected_metadata','depth',0)};
while ~isempty(stack)
 item=stack{end};stack(end)=[];nodes=nodes+1;c.check();assert(nodes<=100000&&item.depth<=32,'SourceRoleMetadata:SelectedMetadataCap');
 cls=builtin('class',item.value);
 if strcmp(cls,'struct')
  names=fieldnames(item.value);
  for element=1:builtin('numel',item.value)
   v=item.value(element);
   if isfield(v,'sha256')&&(isfield(v,'path')||isfield(v,'file'))
    ref=identity(v);p=pathOf(ref);
    for at=1:numel(candidates)
     if strcmp(p,candidates{at}.source.path)&&strcmp(ref.sha256,candidates{at}.source.sha256)
      mentions{end+1}=struct('candidate_source',candidates{at}.source,'candidate_role',candidates{at}.role, ...
       'retained_authority',authority,'selected_metadata_locator',sprintf('%s(%d)',item.path,element), ...
       'literal_original_identity',ref,'coverage_or_retirement_inferred',false); %#ok<AGROW>
     end
    end
   end
   for at=1:numel(names),stack{end+1}=struct('value',{v.(names{at})},'path',sprintf('%s(%d).%s',item.path,element,names{at}),'depth',item.depth+1);end %#ok<AGROW>
  end
 elseif strcmp(cls,'cell')
  for at=1:builtin('numel',item.value),stack{end+1}=struct('value',{item.value{at}},'path',sprintf('%s{%d}',item.path,at),'depth',item.depth+1);end %#ok<AGROW>
 else,assert(ismember(cls,{'char','string','logical','double','single','uint8','uint16','uint32','uint64','int8','int16','int32','int64'}),'SourceRoleMetadata:SelectedOpaque');
 end
end
end
function out=scalarContext(v)
assert(strcmp(builtin('class',v),'struct')&&builtin('numel',v)==1);out=struct();names=fieldnames(v);
for k=1:numel(names)
 x=v.(names{k});cls=builtin('class',x);
 if (ismember(cls,{'logical','double','single','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})&&builtin('numel',x)==1)|| ...
   (strcmp(cls,'char')&&isrow(x)&&numel(x)<=4096)||(strcmp(cls,'string')&&builtin('numel',x)==1)
  out.(names{k})=x;
 end
end
end
function v=identity(v)
assert(strcmp(builtin('class',v),'struct')&&builtin('numel',v)==1);names=fieldnames(v);
assert(all(ismember(names,{'path';'file';'sha256';'bytes'}))&&isfield(v,'sha256')&&xor(isfield(v,'path'),isfield(v,'file')));
p=pathOf(v);assert(strcmp(builtin('class',p),'char')&&isrow(p)&&strcmp(builtin('class',v.sha256),'char')&& ...
 isrow(v.sha256)&&~isempty(regexp(v.sha256,'^[0-9a-f]{64}$','once')));
if isfield(v,'bytes'),assert(strcmp(builtin('class',v.bytes),'double')&&isscalar(v.bytes)&&isfinite(v.bytes)&&v.bytes>=0&&v.bytes==fix(v.bytes));end
end
function p=pathOf(v),if isfield(v,'path'),p=v.path;else,p=v.file;end,end
function yes=same(a,b),yes=strcmp(pathOf(a),pathOf(b))&&strcmp(a.sha256,b.sha256);if isfield(a,'bytes')&&isfield(b,'bytes'),yes=yes&&a.bytes==b.bytes;end,end
function [value,messages]=warnRead(ref,action)
settings=warning('query','all');[m,i]=lastwarn;guard=onCleanup(@()restore(settings,m,i));warning('on','all');lastwarn('');value=[];
if strcmp(action,'header'),messages=evalc('value=whos(''-file'',ref.path);');else,messages=evalc('value=load(ref.path,''core'');');end
clear guard;verify(ref);
end
function restore(settings,m,i),warning(settings);lastwarn(m,i);end
function store(matFile,jsonFile,audit,c)
audit.run_context=c.snapshot();save(matFile,'audit','-v7');for k=1:2,z=load(matFile,'audit');assert(equal(z.audit,audit));end
f=fopen(jsonFile,'w');assert(f>0);guard=onCleanup(@()fclose(f));fprintf(f,'%s\n',jsonencode(audit,PrettyPrint=true));clear guard;
d=dir(fileparts(matFile));assert(sum([d(~[d.isdir]).bytes])+256*1024<=8*1024^2,'SourceRoleMetadata:OutputCapacity','Preserve partial outputs and originals; no automatic allocation.');
end
function postguard(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function ref=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(isequal(id(ref.path),ref)&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath()),'SourceRoleMetadata:Changed');end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[p,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(p{k},p{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
