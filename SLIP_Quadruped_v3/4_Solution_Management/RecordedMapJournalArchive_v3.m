classdef RecordedMapJournalArchive_v3
%RECORDEDMAPJOURNALARCHIVE_V3 Exact plain facts with shared journal prefixes.
% The canonical operational aggregate remains independent and immutable.
% This file never rebuilds a live clock, map, callback or numerical owner.
 methods (Static)
  function receipt=write(file,variable,value,opsReference,context,maximumBytes)
   K=RecordedMapJournalArchive_v3;K.check(context);assert(ischar(variable)&&isvarname(variable));
   assert(~isfile(file)&&isfolder(fileparts(file)));validateattributes(maximumBytes,{'double'},{'scalar','finite','positive'});
   opsReference=K.referenceChecked(opsReference);z=load(opsReference.path,'core');ops=z.core;index=K.ownerIndex(ops);
   originalDigest=C1ScientificDigest_v3(value);state=struct('nodes',0,'matched',0,'unmatched',0,'matched_map_rows',0,'matches',{{}},'kept_unmatched',{{}});
   [compact,state]=K.project(value,'value',0,state,ops,index,opsReference,context);
   archive=struct('schema','recorded-map-prefix-plain-audit-archive-v1','original_variable',variable,'original_value_digest',originalDigest, ...
    'operational_core',opsReference,'value',compact,'projection_audit',state, ...
    'scope','Only exact closed-owner map-row prefixes are factored out. All other values, including snapshot counters/timestamps, remain literal. Unmatched snapshots stay inline. Expansion restores plain historical data, never a live context.', ...
    'new_maps',0,'new_ODE',0);
   stage=[file '.pending.mat'];assert(~isfile(stage));save(stage,'archive','-v7');d=dir(stage);
   assert(d.bytes<=maximumBytes,'RecordedMapArchive:Capacity','No measured storage improvement within the caller cap; original and unqualified stage remain.');
   first=K.read(stage,opsReference,context);second=K.read(stage,opsReference,context);
   assert(isequaln(first,value)&&isequaln(second,value)&&strcmp(C1ScientificDigest_v3(first),originalDigest)&&strcmp(C1ScientificDigest_v3(second),originalDigest));
   K.referenceChecked(opsReference);assert(movefile(stage,file));
   receipt=struct('schema','recorded-map-prefix-archive-native-write-receipt-v1','archive',K.reference(file),'original_variable',variable, ...
    'source_value_digest',originalDigest,'operational_core',opsReference,'matched_snapshots',state.matched,'unmatched_snapshots_kept',state.unmatched, ...
    'matched_map_rows',state.matched_map_rows,'matched_map_rows_scope','Sum of referenced prefix lengths, including repeated references; not new or unique physical map executions.', ...
    'all_other_values_literal',true,'two_independent_expansions_equal',true,'raw_numeric_bits_digest_equal',true, ...
    'new_maps',0,'new_ODE',0);
  end
  function value=read(file,opsReference,context)
   if nargin<3,context=[];end;K=RecordedMapJournalArchive_v3;K.check(context);opsReference=K.referenceChecked(opsReference);
   z=load(file,'archive');a=z.archive;assert(strcmp(a.schema,'recorded-map-prefix-plain-audit-archive-v1')&&strcmp(a.operational_core.sha256,opsReference.sha256));
   z=load(opsReference.path,'core');ops=z.core;K.ownerIndex(ops);
   [value,~]=K.expand(a.value,0,0,ops,opsReference,context);
   assert(strcmp(C1ScientificDigest_v3(value),a.original_value_digest),'RecordedMapArchive:Roundtrip','Expanded facts differ in class/shape/field order/raw numeric bits.');
  end
 end
 methods (Static,Access=private)
  function index=ownerIndex(ops)
   assert(strcmp(ops.schema,'PK-native-literal-operational-journal-core-audit-v1')&&ops.completed&&isempty(ops.unknown_core_HOLD));
   index=containers.Map('KeyType','char','ValueType','double');
   for k=1:numel(ops.records)
    r=ops.records{k};if ~strcmp(r.variable,'closed'),continue,end;s=r.literal_value.run_context;key=char(s.identity);
    assert(~isKey(index,key),'RecordedMapArchive:DuplicateOwner','Canonical aggregate has duplicate closed owner identity.');index(key)=k;
   end
  end
  function [out,s]=project(v,path,depth,s,ops,index,opsRef,ctx)
   K=RecordedMapJournalArchive_v3;s.nodes=s.nodes+1;assert(depth<=128&&s.nodes<=3000000);if mod(s.nodes,256)==0,K.check(ctx);end
   snapshot=K.schema(v,'shared-native-deadline-map-journal-v1')&&all(isfield(v,{'identity','maps','map_attempts','map_completed','map_unfinished'}));
   if snapshot
    key=char(v.identity);reason='owner not in canonical closed aggregate';matched=false;
    if isKey(index,key)
     at=index(key);closed=ops.records{at}.literal_value.run_context;n=numel(v.maps);
     reason='snapshot not a finished exact prefix with matching counters';
     if iscell(v.maps)&&n<=numel(closed.maps)&&isscalar(v.map_attempts)&&v.map_attempts==n&&v.map_unfinished==0
      prefix=reshape(closed.maps(1:n),size(v.maps));
      completed=sum(cellfun(@(r)r.completed,prefix));
      if completed==v.map_completed&&isequaln(v.maps,prefix)&&strcmp(C1ScientificDigest_v3(v.maps),C1ScientificDigest_v3(prefix))
       marker=struct('schema','exact-recorded-map-prefix-reference-v1','operational_core_sha256',opsRef.sha256, ...
        'entry_index',at,'owner_identity',key,'map_count',n,'map_shape',size(v.maps),'maps_digest',C1ScientificDigest_v3(v.maps));
       out=v;out.maps=marker;s.matched=s.matched+1;s.matched_map_rows=s.matched_map_rows+n;
       s.matches{end+1}=struct('path',path,'owner',key,'canonical_entry',at,'prefix_count',n,'maps_digest',marker.maps_digest);matched=true;
      end
     end
    end
    if matched
     keys=fieldnames(v);for j=1:numel(keys),name=keys{j};if strcmp(name,'maps'),continue,end;[out.(name),s]=K.project(v.(name),[path '.' name],depth+1,s,ops,index,opsRef,ctx);end
     return
    end
    s.unmatched=s.unmatched+1;s.kept_unmatched{end+1}=struct('path',path,'owner',key,'reason',reason);
   end
   if isstruct(v)
    assert(~K.schema(v,'exact-recorded-map-prefix-reference-v1'),'RecordedMapArchive:AlreadyReferenced','Original value already contains a prefix marker.');
    out=v;keys=fieldnames(v);for n=1:numel(v),for j=1:numel(keys),name=keys{j};[out(n).(name),s]=K.project(v(n).(name),sprintf('%s(%d).%s',path,n,name),depth+1,s,ops,index,opsRef,ctx);end,end
   elseif iscell(v),out=cell(size(v));for n=1:numel(v),[out{n},s]=K.project(v{n},sprintf('%s{%d}',path,n),depth+1,s,ops,index,opsRef,ctx);end
   else,assert((isnumeric(v)||islogical(v)||ischar(v)||isstring(v))&&~issparse(v),'RecordedMapArchive:UnknownClass','Unknown value must remain HOLD.');out=v;end
  end
  function [out,count]=expand(v,depth,count,ops,opsRef,ctx)
   K=RecordedMapJournalArchive_v3;count=count+1;assert(depth<=128&&count<=3000000);if mod(count,256)==0,K.check(ctx);end
   if K.schema(v,'exact-recorded-map-prefix-reference-v1')
    assert(strcmp(v.operational_core_sha256,opsRef.sha256)&&v.entry_index>=1&&v.entry_index<=numel(ops.records));r=ops.records{v.entry_index};assert(strcmp(r.variable,'closed'));
    closed=r.literal_value.run_context;assert(strcmp(closed.identity,v.owner_identity)&&v.map_count<=numel(closed.maps));
    out=reshape(closed.maps(1:v.map_count),v.map_shape);assert(strcmp(C1ScientificDigest_v3(out),v.maps_digest));return
   end
   if isstruct(v),out=v;keys=fieldnames(v);for n=1:numel(v),for j=1:numel(keys),name=keys{j};[out(n).(name),count]=K.expand(v(n).(name),depth+1,count,ops,opsRef,ctx);end,end
   elseif iscell(v),out=cell(size(v));for n=1:numel(v),[out{n},count]=K.expand(v{n},depth+1,count,ops,opsRef,ctx);end
   else,assert((isnumeric(v)||islogical(v)||ischar(v)||isstring(v))&&~issparse(v));out=v;end
  end
  function check(c),if ~isempty(c),assert(isa(c,'NumericalRunContext_v3'));c.check();end,end
  function yes=schema(v,name)
   yes=isstruct(v)&&isscalar(v)&&isfield(v,'schema')&& ...
    ((ischar(v.schema)&&(isrow(v.schema)||isempty(v.schema)))||(isstring(v.schema)&&isscalar(v.schema)))&&strcmp(v.schema,name);
  end
  function r=referenceChecked(r)
   K=RecordedMapJournalArchive_v3;if isfield(r,'path'),p=r.path;else,p=r.file;end;now=K.reference(p);assert(strcmp(now.sha256,r.sha256));if isfield(r,'bytes'),assert(now.bytes==r.bytes);end;r=now;
  end
  function r=reference(p),assert(isfile(p));d=dir(p);r=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
 end
end
