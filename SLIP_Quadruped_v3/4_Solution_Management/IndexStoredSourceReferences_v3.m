function audit=IndexStoredSourceReferences_v3(o)
% Index explicit identities in finite retained metadata; never infer coverage.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);
methods=cellfun(@(n)id(which(n)),{mfilename,'V3Root_v3','V3AddPaths_v3','V3Path_v3', ...
 'RoundSHA256_v3','C1ScientificDigest_v3','NumericalRunContext_v3','ArtifactOutputPath_v3'},'UniformOutput',false);
methods=uniqueRefs(methods);
if strcmp(o.Action,'methods'),audit=struct('sources',{methods},'raw_payloads_decoded',0);return,end
c=o.RunContext;c.check();assert(strcmp(o.Action,'index'));
assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'DeclarationSource';'SourceFiles';'OutputID'})));
verify(o.DeclarationSource);decl=jsondecode(fileread(o.DeclarationSource.path));
assert(strcmp(decl.schema,'finite-large-NO-candidates-and-retained-authority-reference-index-declarations-v1')&& ...
 numel(decl.candidates)<=64&&numel(decl.authorities)<=48);
candidates=reshape(num2cell(decl.candidates),1,[]);authorities=reshape(num2cell(decl.authorities),1,[]);
inputs=uniqueRefs([{o.DeclarationSource},cellfun(@(v)v.source,candidates,'UniformOutput',false), ...
 cellfun(@(v)v.source,authorities,'UniformOutput',false),methods]);
assert(equal(inputs,uniqueRefs(o.SourceFiles)));postguard(inputs,c);
[matFile,layout]=ArtifactOutputPath_v3('audits',o.OutputID,'references','mat');
[jsonFile,~]=ArtifactOutputPath_v3('audits',o.OutputID,'references','json');
rows=cell(1,numel(candidates));scans=cell(1,numel(authorities));nodes=0;aggregateDecoded=0;
audit=struct('schema','bounded-retained-authority-explicit-reference-index-v1','declaration_source',o.DeclarationSource, ...
 'candidate_rows',{rows},'authority_scans',{scans},'all_authority_reference_walks_complete',false, ...
 'maximum_global_metadata_nodes',2000000,'maximum_metadata_depth',128,'maximum_single_authority_decoded_bytes',64*1024^2, ...
 'maximum_aggregate_authority_decoded_bytes',256*1024^2,'maximum_output_bytes',8*1024^2, ...
 'candidate_payloads_loaded',0,'original_scientific_coverage_or_retirement_inferred',false, ...
 'object_load_hooks_instrumented',false,'method_sources',{methods},'layout',layout,'new_maps',0,'new_ODE',0);
store();
for at=1:numel(candidates)
 c.check();ref=candidates{at}.source;[header,messages]=headerOnly(ref);
 rows{at}=struct('source',ref,'declared_role',candidates{at}.role,'native_variable_header',header, ...
  'literal_WHOS_messages',messages,'raw_payload_loaded',false,'exact_path_and_SHA_mentions',{{}}, ...
  'same_path_different_or_missing_SHA_mentions',{{}},'source_has_complete_retained_coverage_inferred',false);
 audit.candidate_rows=rows;store();
end
for at=1:numel(authorities)
 c.check();ref=authorities{at}.source;[header,messages]=headerOnly(ref);
 scan=struct('source',ref,'declared_authority_role',authorities{at}.role,'native_variable_header',header, ...
  'literal_WHOS_messages',messages,'loaded',false,'reference_walk_complete',false,'opaque_frontiers',{{}},'failure',struct());
 try
  assert(isempty(messages)&&sum([header.bytes])<=64*1024^2&&aggregateDecoded+sum([header.bytes])<=256*1024^2, ...
   'SourceRefIndex:ReadCapacity','Retained metadata READ bounds are binding WHOS estimates, not peak RSS.');
  assert(all(ismember({header.class},{'struct','cell','double','single','logical','char','string','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})), ...
   'SourceRefIndex:TopClass','Unknown retained top-level classes remain uninspected.');
  assert(nodes<2000000,'SourceRefIndex:NodeCapacity','The global metadata walk capacity is binding.');
  aggregateDecoded=aggregateDecoded+sum([header.bytes]);loaded=[];
  settings=warning('query','all');[oldMessage,oldID]=lastwarn;guard=onCleanup(@()restore(settings,oldMessage,oldID));warning('on','all');lastwarn('');
  loadMessages=evalc('loaded=load(ref.path);');clear guard;scan.literal_load_messages=loadMessages;scan.loaded=true;
  assert(isempty(loadMessages),'SourceRefIndex:LoadMessages','Loaded metadata with warnings remains HOLD.');
  stack={struct('value',{loaded},'path','payload','depth',0,'parent_summary',struct())};
  while ~isempty(stack)
   item=stack{end};stack(end)=[];nodes=nodes+1;c.check();
   assert(nodes<=2000000&&item.depth<=128,'SourceRefIndex:NodeCapacity','Preserve the partial explicit-reference index on capacity refusal.');
   cls=builtin('class',item.value);
   if strcmp(cls,'struct')
    names=fieldnames(item.value);
    for element=1:builtin('numel',item.value)
     value=item.value(element);identityPath='';
     if isfield(value,'path')&&strcmp(builtin('class',value.path),'char')&&isrow(value.path),identityPath=value.path;
     elseif isfield(value,'file')&&strcmp(builtin('class',value.file),'char')&&isrow(value.file),identityPath=value.file;end
     if ~isempty(identityPath)
      for candidateAt=1:numel(rows)
       if ~strcmp(rows{candidateAt}.source.path,identityPath),continue,end
       mention=struct('authority',ref,'authority_role',authorities{at}.role,'field_path',sprintf('%s(%d)',item.path,element), ...
        'literal_identity',value,'identity_field_names',{names},'literal_immediate_parent_scalar_context',item.parent_summary, ...
        'coverage_interpretation','EXPLICIT_IDENTITY_REFERENCE_ONLY_NOT_A_COMPLETE_COVERAGE_CERTIFICATE');
       % Retain the identity fields only; surrounding payload is not copied.
       selected=intersect(names,{'path';'file';'sha256';'bytes'},'stable');mention.literal_identity=struct();
       for identityAt=1:numel(selected)
        identityField=selected{identityAt};identityValue=value.(identityField);
        identityClass=builtin('class',identityValue);
        if (strcmp(identityClass,'char')&&isrow(identityValue)&&numel(identityValue)<=8192)|| ...
          (strcmp(identityField,'bytes')&&ismember(identityClass,{'double','single','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})&&isscalar(identityValue)&&isreal(identityValue)&&isfinite(identityValue))
         mention.literal_identity.(identityField)=identityValue;
        else,mention.identity_field_omitted_as_non_scalar_metadata=identityField;end
       end
       if isfield(value,'sha256')&&strcmp(builtin('class',value.sha256),'char')&&strcmp(value.sha256,rows{candidateAt}.source.sha256)
        rows{candidateAt}.exact_path_and_SHA_mentions{end+1}=mention;
       else,rows{candidateAt}.same_path_different_or_missing_SHA_mentions{end+1}=mention;end
      end
     end
     for fieldAt=1:numel(names)
      child=value.(names{fieldAt});parentSummary=struct();
      if strcmp(builtin('class',child),'struct')&&builtin('numel',child)==1&&(isfield(child,'path')||isfield(child,'file')),parentSummary=smallContext(value);end
      stack{end+1}=struct('value',{child},'path',sprintf('%s(%d).%s',item.path,element,names{fieldAt}),'depth',item.depth+1,'parent_summary',parentSummary);
     end
    end
   elseif strcmp(cls,'cell')
    for element=1:builtin('numel',item.value),stack{end+1}=struct('value',{item.value{element}},'path',sprintf('%s{%d}',item.path,element),'depth',item.depth+1,'parent_summary',struct());end
   elseif ~ismember(cls,{'double','single','logical','char','string','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})
    scan.opaque_frontiers{end+1}=struct('path',item.path,'class',cls,'shape',builtin('size',item.value),'properties_or_getters_walked',false);
   end
   if mod(nodes,25000)==0,audit.candidate_rows=rows;scans{at}=scan;audit.authority_scans=scans;store();end
  end
  scan.reference_walk_complete=isempty(scan.opaque_frontiers);clear loaded stack;
 catch err
  scan.failure=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);clear loaded;
  if strcmp(err.identifier,'NumericalRunContext_v3:Deadline'),scans{at}=scan;audit.authority_scans=scans;audit.candidate_rows=rows;store();rethrow(err),end
 end
 scans{at}=scan;audit.authority_scans=scans;audit.candidate_rows=rows;store();verify(ref);
end
audit.all_authority_reference_walks_complete=all(cellfun(@(v)v.reference_walk_complete,scans));
audit.global_metadata_nodes=nodes;audit.aggregate_reported_decoded_authority_bytes=aggregateDecoded;
audit.exact_reference_candidate_count=sum(cellfun(@(v)~isempty(v.exact_path_and_SHA_mentions),rows));
audit.unmatched_candidates_are_not_established_uncovered_globally=true;
postguard(inputs,c);audit.all_registered_sources_and_methods_postguarded=true;store();
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
 function store()
  audit.run_context=c.snapshot();audit.global_metadata_nodes=nodes;
  save(matFile,'audit','-v7');for pass=1:2,back=load(matFile,'audit');assert(equal(back.audit,audit));end
  fid=fopen(jsonFile,'w');assert(fid>0);closeFile=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',jsonencode(audit,PrettyPrint=true));clear closeFile;
  listing=dir(fileparts(matFile));assert(sum([listing(~[listing.isdir]).bytes])+256*1024<=8*1024^2,'SourceRefIndex:StorageCapacity','All partial index outputs and explicit future closure reserve remain within8MiB.');
 end
end
function out=smallContext(value)
out=struct();for key=fieldnames(value).'
 v=value.(key{1});cls=builtin('class',v);
 if (ismember(cls,{'double','single','logical','uint8','uint16','uint32','uint64','int8','int16','int32','int64'})&&builtin('numel',v)==1)|| ...
   (strcmp(cls,'char')&&isrow(v)&&numel(v)<=2048)||(strcmp(cls,'string')&&isscalar(v))
  out.(key{1})=v;
 end
end
end
function [header,messages]=headerOnly(ref),settings=warning('query','all');[message,identifier]=lastwarn;guard=onCleanup(@()restore(settings,message,identifier));warning('on','all');lastwarn('');header=[];messages=evalc('header=whos(''-file'',ref.path);');clear guard;verify(ref);end
function restore(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function postguard(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function ref=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(isequal(id(ref.path),ref)&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath()),'SourceRefIndex:Changed','An exact candidate, retained authority or method changed.');end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[paths,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(paths{k},paths{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
