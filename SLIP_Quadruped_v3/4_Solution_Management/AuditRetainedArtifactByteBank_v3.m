function result=AuditRetainedArtifactByteBank_v3(o)
% Fresh original byte comparisons and explicit lookup refusal controls.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);m=RetainedArtifactByteBank_v3(struct('Action','methods'));
methods=uniqueRefs([m.sources,{id(which(mfilename))}]);
if strcmp(o.Action,'methods'),result=struct('sources',{methods},'source_payloads_decoded',0);return,end
c=o.RunContext;c.check();assert(strcmp(o.Action,'audit'));
assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'BankSource';'IndexSource';'BuildReceipt';'BuildClosed';'DeclarationSource';'ExpectedBuilderSHA256';'SourceFiles';'OutputID'})));
decl=jsondecode(codeText(o.DeclarationSource));sources=reshape(num2cell(decl.sources),1,[]);
assert(decl.source_count==22&&numel(sources)==22&&decl.named_source_bytes==6558803);
originals=cellfun(@(v)v.source,sources,'UniformOutput',false);
inputs=uniqueRefs([{o.BankSource,o.IndexSource,o.BuildReceipt,o.BuildClosed,o.DeclarationSource},originals,methods]);
assert(equal(inputs,uniqueRefs(o.SourceFiles)));postguard(inputs,c);
z=small(o.BuildClosed,'closed');closed=z.closed;z=small(o.BuildReceipt,'receipt');built=z.receipt;
assert(closed.result_manifest_complete&&closed.helper_source_unchanged&&closed.shared_core_epoch_unchanged&& ...
 isempty(fieldnames(closed.failure))&&closed.run_context.map_attempts==0&&closed.run_context.map_unfinished==0&& ...
 ~strcmp(closed.run_context.identity,c.Identity)&&strcmp(closed.helper_source.sha256,o.ExpectedBuilderSHA256));
assert(bound(closed,o.BankSource)&&bound(closed,o.IndexSource)&&bound(closed,o.BuildReceipt)&& ...
 strcmp(built.schema,'retained-artifact-exact-byte-bank-build-receipt-v1')&&built.source_count==22&&built.original_named_bytes==6558803&& ...
 built.original_sources_retired==0&&built.two_whole_bank_and_index_C1_readbacks_equal&&built.every_original_file_byte_compared_twice&& ...
 strcmp(built.run_context.identity,closed.run_context.identity)&&isequal(built.bank_source,o.BankSource)&&isequal(built.index_source,o.IndexSource));
z=small(o.IndexSource,'index');index=z.index;
assert(strcmp(index.schema,'retained-artifact-exact-relative-locator-index-v1')&&isequal(index.bank_source,o.BankSource)&&numel(index.entries)==22);
assert(isequal(index.source_declaration,o.DeclarationSource)&&strcmp(index.literal_source_declaration_UTF8,codeText(o.DeclarationSource)));
for k=1:numel(index.source_time_method_sources)
 ref=index.source_time_method_sources{k};bytes=unicode2native(index.method_UTF8{k},'UTF-8').';
 assert(isa(bytes,'uint8')&&numel(bytes)==ref.bytes&&strcmp(byteSHA(bytes),ref.sha256));
end
checks=cell(1,22);
for k=1:22
 c.check();d=sources{k};answer=get(o.BankSource,o.IndexSource,d.relative_locator,d.source.sha256,c,m.sources);
 expected=readBytes(d.source);
 assert(isequaln(answer.bytes,expected)&&strcmp(C1ScientificDigest_v3(answer.bytes),C1ScientificDigest_v3(expected))&& ...
  isequal(answer.receipt.entry.original_source,d.source)&&strcmp(answer.receipt.entry.relative_locator,d.relative_locator)&& ...
  strcmp(answer.receipt.entry.role,d.role)&&answer.receipt.exact_original_container_bytes_returned&&~answer.receipt.original_payload_decoded);
 assert(isequal(index.entries{k},answer.receipt.entry));
 checks{k}=struct('original_source',d.source,'relative_locator',d.relative_locator,'role',d.role, ...
  'exact_uint8_class_shape_isequaln_C1_and_original_SHA_equal',true,'original_byte_C1',C1ScientificDigest_v3(expected));
end
negative={};d=sources{1};bad=o.BankSource;bad.sha256=repmat('0',1,64);
negative{end+1}=refuse(@()get(bad,o.IndexSource,d.relative_locator,d.source.sha256,c,m.sources),'ArtifactBank:SourceChanged','changed-bank-SHA');
bad=o.IndexSource;bad.sha256=repmat('0',1,64);
negative{end+1}=refuse(@()get(o.BankSource,bad,d.relative_locator,d.source.sha256,c,m.sources),'ArtifactBank:SourceChanged','changed-index-SHA');
negative{end+1}=refuse(@()get(o.BankSource,o.IndexSource,d.relative_locator,repmat('0',1,64),c,m.sources),'ArtifactBank:OriginalSHA','wrong-original-SHA');
negative{end+1}=refuse(@()get(o.BankSource,o.IndexSource,'__unknown__',d.source.sha256,c,m.sources),'ArtifactBank:UnknownLocator','unknown-locator');
negative{end+1}=refuse(@()get(o.BankSource,o.IndexSource,'../escape',d.source.sha256,c,m.sources),'ArtifactBank:Locator','parent-traversal');
negative{end+1}=refuse(@()get(o.BankSource,o.IndexSource,['bad' char(92) 'key'],d.source.sha256,c,m.sources),'MATLAB:assertion:failed','single-backslash');
negative{end+1}=refuse(@()get(o.BankSource,o.IndexSource,upper(d.relative_locator),d.source.sha256,c,m.sources),'ArtifactBank:UnknownLocator','no-case-insensitive-fallback');
% Small synthetic fixture files exercise index collisions and byte tampering.
fixture=uint8('synthetic MATLAB source bytes').';
fixtureBank=struct('schema','retained-artifact-exact-byte-bank-v1','blocks',{{fixture}},'source_count',1, ...
 'unique_byte_block_count',1,'inputs_decoded_as_MAT_or_JSON',false,'scientific_coverage_or_source_release_inferred',false);
fixtureBankRef=saveValue(o.OutputID,'control-bank','bank',fixtureBank);
entry=struct('relative_locator','fixture/code.m.txt','original_source',struct('path','/synthetic/code.m.txt','sha256',byteSHA(fixture),'bytes',numel(fixture)), ...
 'role','synthetic-code','representation','exact-source-container-bytes','block_index',1,'whole_byte_value_C1',C1ScientificDigest_v3(fixture));
fixtureIndex=struct('schema','retained-artifact-exact-relative-locator-index-v1','bank_source',fixtureBankRef,'whole_bank_value_C1',C1ScientificDigest_v3(fixtureBank),'entries',{{entry}});
fixtureIndexRef=saveValue(o.OutputID,'control-index','index',fixtureIndex);
positive=get(fixtureBankRef,fixtureIndexRef,entry.relative_locator,entry.original_source.sha256,c,m.sources);assert(isequal(positive.bytes,fixture));
duplicate=fixtureIndex;duplicate.entries{2}=entry;duplicateRef=saveValue(o.OutputID,'duplicate-index','index',duplicate);
negative{end+1}=refuse(@()get(fixtureBankRef,duplicateRef,entry.relative_locator,entry.original_source.sha256,c,m.sources),'ArtifactBank:LocatorCollision','duplicate-locator');
caseIndex=fixtureIndex;caseEntry=entry;caseEntry.relative_locator=upper(entry.relative_locator);caseIndex.entries{2}=caseEntry;
caseRef=saveValue(o.OutputID,'case-index','index',caseIndex);
negative{end+1}=refuse(@()get(fixtureBankRef,caseRef,entry.relative_locator,entry.original_source.sha256,c,m.sources),'ArtifactBank:LocatorCollision','case-colliding-locator');
changed=fixtureBank;changed.blocks{1}(1)=bitxor(changed.blocks{1}(1),uint8(1));changedRef=saveValue(o.OutputID,'changed-bank','bank',changed);
changedIndex=fixtureIndex;changedIndex.bank_source=changedRef;changedIndex.whole_bank_value_C1=C1ScientificDigest_v3(changed);
changedIndexRef=saveValue(o.OutputID,'changed-index','index',changedIndex);
negative{end+1}=refuse(@()get(changedRef,changedIndexRef,entry.relative_locator,entry.original_source.sha256,c,m.sources),'ArtifactBank:ByteMismatch','code-byte-mismatch');
postguard(inputs,c);
result=struct('schema','independent-retained-artifact-byte-bank-whole-original-and-lookup-audit-v1','passed',true, ...
 'bank_source',o.BankSource,'index_source',o.IndexSource,'builder_actual_closed',o.BuildClosed,'source_declaration',o.DeclarationSource, ...
 'original_comparisons',{checks},'original_count',22,'negative_controls',{negative},'negative_control_count',numel(negative), ...
 'every_original_byte_and_lookup_independently_compared',true,'source_time_method_UTF8_SHA256_verified_without_current_path_substitution',true, ...
 'builder_and_auditor_contexts_distinct',true,'synthetic_fixture_sources_are_not_scientific_authorities',true, ...
 'original_payloads_decoded',0,'source_consumer_bindings_still_require_review',true,'original_retirement_authorized',false, ...
 'methods',{methods},'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
resultRef=saveValue(o.OutputID,'audit','result',result);
for pass=1:2,z=small(resultRef,'result');assert(equal(z.result,result));end
folder=fileparts(resultRef.path);listing=dir(folder);buildFolder=fileparts(o.BankSource.path);buildFiles=dir(buildFolder);
assert(sum([listing(~[listing.isdir]).bytes])+sum([buildFiles(~[buildFiles.isdir]).bytes])+o.BuildClosed.bytes+512*1024<=8*1024^2, ...
 'ArtifactBankAudit:StorageCapacity','Count bank and all audit/control outputs plus actual builder closure and future original/copied audit closure reserve.');
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
end
function answer=get(bank,index,locator,sha,c,methods)
answer=RetainedArtifactByteBank_v3(struct('Action','lookup','RunContext',c,'BankSource',bank,'IndexSource',index, ...
 'RelativeLocator',locator,'ExpectedOriginalSHA256',sha,'SourceFiles',{uniqueRefs([{bank,index},methods])}));
end
function control=refuse(call,expected,label),actual='';try,call();catch err,actual=err.identifier;end;assert(strcmp(actual,expected),'ArtifactBankAudit:Control','%s expected %s actual %s.',label,expected,actual);control=struct('label',label,'expected',expected,'actual',actual,'passed',true);end
function ref=saveValue(outputID,role,name,value),[file,~]=ArtifactOutputPath_v3('audits',outputID,role,'mat');payload=struct();payload.(name)=value;save(file,'-struct','payload','-v7');ref=id(file);end
function text=codeText(ref),bytes=readBytes(ref);text=native2unicode(bytes.','UTF-8');assert(isequal(unicode2native(text,'UTF-8').',bytes));end
function bytes=readBytes(ref),verify(ref);fid=fopen(ref.path,'rb');assert(fid>0);guard=onCleanup(@()fclose(fid));bytes=fread(fid,Inf,'*uint8');clear guard;assert(numel(bytes)==ref.bytes&&strcmp(byteSHA(bytes),ref.sha256));verify(ref);end
function value=byteSHA(bytes),engine=java.security.MessageDigest.getInstance('SHA-256');engine.update(bytes);raw=typecast(engine.digest(),'uint8');value=lower(reshape(dec2hex(raw,2).',1,[]));end
function z=small(ref,name),verify(ref);h=whos('-file',ref.path);assert(isscalar(h)&&strcmp(h.name,name)&&strcmp(h.class,'struct')&&isequal(h.size,[1 1])&&h.bytes<=16*1024^2);z=load(ref.path,name);verify(ref);end
function postguard(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=bound(closed,ref),yes=any(cellfun(@(v)isequal(v,ref),closed.result_sources));end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function ref=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(isequal(id(ref.path),ref)&&strcmp(ref.path,char(java.io.File(ref.path).getCanonicalPath()))&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath()));end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[paths,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(paths{k},paths{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
