function result=RetainedArtifactByteBank_v3(o)
% Exact original containers, indexed by relative locator and original SHA.
% This bank does not decode inputs or establish their scientific coverage.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);methods=methodSources();
if strcmp(o.Action,'methods'),result=struct('sources',{methods},'source_payloads_decoded',0);return,end
c=o.RunContext;c.check();
if strcmp(o.Action,'build')
    result=build(o,methods,c,r);
elseif strcmp(o.Action,'lookup')
    result=lookup(o,methods,c);
else
    error('ArtifactBank:Action','Use build, lookup or methods.');
end
end

function receipt=build(o,methods,c,r)
assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'Sources';'SourceFiles';'OutputID';'CallerSource';'DeclarationSource'})));
methods=uniqueRefs([methods,{o.CallerSource}]);
assert(iscell(o.Sources)&&numel(o.Sources)>=1&&numel(o.Sources)<=22,'ArtifactBank:SourceCount','The pilot admits at most22 exact sources.');
refs=cellfun(@(v)v.source,o.Sources,'UniformOutput',false);
assert(equal(uniqueRefs(o.SourceFiles),uniqueRefs([refs,methods,{o.DeclarationSource}])),'ArtifactBank:Registration','Register the complete exact source and method union.');
postguard([refs,methods,{o.DeclarationSource}],c);locators=cell(1,numel(refs));
for k=1:numel(refs)
    d=o.Sources{k};assert(isequal(sort(fieldnames(d)),sort({'source';'relative_locator';'role'})));
    validLocator(d.relative_locator);assert(ischar(d.role)&&isrow(d.role)&&~isempty(d.role));
    assert(strcmp(d.source.path,fullfile(r,strrep(d.relative_locator,'/',filesep))));
    locators{k}=d.relative_locator;
end
assert(numel(unique(lower(string(locators))))==numel(locators),'ArtifactBank:LocatorCollision','Duplicate or case-colliding locators refuse.');
assert(all(cellfun(@(v)v.bytes<=128*1024^2,refs))&&sum(cellfun(@(v)v.bytes,refs))<=256*1024^2, ...
    'ArtifactBank:ReadCapacity','Exact file-byte read allocations are binding; inputs are never MAT decoded.');
blocks={};entries=cell(1,numel(refs));blockSHAs={};
for k=1:numel(refs)
    c.check();bytes=readBytes(refs{k});digest=C1ScientificDigest_v3(bytes);at=find(strcmp(blockSHAs,refs{k}.sha256));
    if isempty(at)
        at=numel(blocks)+1;blocks{at}=bytes;blockSHAs{at}=refs{k}.sha256;
    else
        assert(isscalar(at)&&isequaln(blocks{at},bytes)&&strcmp(C1ScientificDigest_v3(blocks{at}),digest),'ArtifactBank:HashCollision','Digest-only deduplication is forbidden.');
    end
    entries{k}=struct('relative_locator',locators{k},'original_source',refs{k},'role',o.Sources{k}.role, ...
        'representation','exact-source-container-bytes','block_index',at,'whole_byte_value_C1',digest);
end
bank=struct('schema','retained-artifact-exact-byte-bank-v1','blocks',{blocks}, ...
    'source_count',numel(refs),'unique_byte_block_count',numel(blocks), ...
    'inputs_decoded_as_MAT_or_JSON',false,'scientific_coverage_or_source_release_inferred',false);
[bankFile,layout]=ArtifactOutputPath_v3('audits',o.OutputID,'bank','mat');
[indexFile,indexLayout]=ArtifactOutputPath_v3('audits',o.OutputID,'index','mat');
[receiptFile,receiptLayout]=ArtifactOutputPath_v3('audits',o.OutputID,'receipt','mat');
save(bankFile,'bank','-v7');bankRef=id(bankFile);bankDigest=C1ScientificDigest_v3(bank);
index=struct('schema','retained-artifact-exact-relative-locator-index-v1','bank_source',bankRef, ...
    'whole_bank_value_C1',bankDigest,'entries',{entries},'historical_source_root',r, ...
    'source_declaration',o.DeclarationSource,'literal_source_declaration_UTF8',codeText(o.DeclarationSource), ...
    'source_time_method_sources',{methods},'method_UTF8',{cellfun(@codeText,methods,'UniformOutput',false)}, ...
    'original_container_bytes_preserved',true,'source_properties_or_scientific_flags_reinterpreted',false, ...
    'run_context',c.snapshot());
save(indexFile,'index','-v7');indexRef=id(indexFile);
for pass=1:2
    c.check();b=loadBounded(bankRef,'bank');x=loadBounded(indexRef,'index');
    assert(equal(b.bank,bank)&&equal(x.index,index));
    for k=1:numel(refs)
        original=readBytes(refs{k});kept=b.bank.blocks{x.index.entries{k}.block_index};
        assert(isequaln(original,kept)&&strcmp(byteSHA(kept),refs{k}.sha256)&&strcmp(C1ScientificDigest_v3(kept),entries{k}.whole_byte_value_C1));
    end
end
postguard([refs,methods,{o.DeclarationSource}],c);
receipt=struct('schema','retained-artifact-exact-byte-bank-build-receipt-v1','bank_source',bankRef,'index_source',indexRef, ...
    'source_count',numel(refs),'unique_byte_block_count',numel(blocks),'original_named_bytes',sum(cellfun(@(v)v.bytes,refs)), ...
    'original_sources',{refs},'two_whole_bank_and_index_C1_readbacks_equal',true, ...
    'every_original_file_byte_compared_twice',true,'all_originals_and_methods_postguarded',true, ...
    'layout',layout,'index_layout',indexLayout,'receipt_layout',receiptLayout, ...
    'maximum_output_bytes',8*1024^2,'future_actual_closed_original_and_copy_reserve_bytes',512*1024, ...
    'future_actual_closure_bytes_measured',false,'independent_other_owner_audit_required',true, ...
    'consumer_bindings_review_required_before_original_retirement',true, ...
    'original_sources_retired',0,'scientific_payloads_decoded',0,'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
save(receiptFile,'receipt','-v7');receiptRef=id(receiptFile);
for pass=1:2,z=loadBounded(receiptRef,'receipt');assert(equal(z.receipt,receipt));end
assert(bankRef.bytes+indexRef.bytes+receiptRef.bytes+512*1024<=8*1024^2,'ArtifactBank:StorageCapacity','Keep complete candidates and originals; no automatic cap change.');
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
end

function answer=lookup(o,methods,c)
assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'BankSource';'IndexSource';'RelativeLocator';'ExpectedOriginalSHA256';'SourceFiles'})));
validLocator(o.RelativeLocator);assert(ischar(o.ExpectedOriginalSHA256)&&~isempty(regexp(o.ExpectedOriginalSHA256,'^[0-9a-f]{64}$','once')));
refs=uniqueRefs([{o.BankSource,o.IndexSource},methods]);assert(equal(refs,uniqueRefs(o.SourceFiles)));postguard(refs,c);
z=loadBounded(o.IndexSource,'index');index=z.index;
assert(strcmp(index.schema,'retained-artifact-exact-relative-locator-index-v1')&&isequal(index.bank_source,o.BankSource));
keys=cellfun(@(v)v.relative_locator,index.entries,'UniformOutput',false);
assert(numel(unique(lower(string(keys))))==numel(keys),'ArtifactBank:LocatorCollision','Index locators must be unique across case.');
at=find(strcmp(keys,o.RelativeLocator));assert(isscalar(at),'ArtifactBank:UnknownLocator','Only an exact original relative locator resolves.');
entry=index.entries{at};assert(strcmp(entry.original_source.sha256,o.ExpectedOriginalSHA256),'ArtifactBank:OriginalSHA','The original source SHA must match the caller declaration.');
z=loadBounded(o.BankSource,'bank');bank=z.bank;
assert(strcmp(bank.schema,'retained-artifact-exact-byte-bank-v1')&&strcmp(C1ScientificDigest_v3(bank),index.whole_bank_value_C1));
bytes=bank.blocks{entry.block_index};assert(isa(bytes,'uint8')&&iscolumn(bytes)&&numel(bytes)==entry.original_source.bytes&& ...
    strcmp(byteSHA(bytes),o.ExpectedOriginalSHA256)&&strcmp(C1ScientificDigest_v3(bytes),entry.whole_byte_value_C1),'ArtifactBank:ByteMismatch','Bank bytes must match the original file identity.');
postguard(refs,c);answer=struct('bytes',bytes,'receipt',struct('schema','retained-artifact-exact-byte-lookup-receipt-v1', ...
    'bank_source',o.BankSource,'index_source',o.IndexSource,'entry',entry, ...
    'exact_original_container_bytes_returned',true,'original_payload_decoded',false, ...
    'scientific_coverage_or_source_release_inferred',false,'methods',{methods},'run_context',c.snapshot()));
end
function refs=methodSources()
names={'RetainedArtifactByteBank_v3','ArtifactOutputPath_v3','V3Root_v3','V3AddPaths_v3','V3Path_v3','RoundSHA256_v3','C1ScientificDigest_v3','NumericalRunContext_v3'};
refs=uniqueRefs(cellfun(@(n)id(which(n)),names,'UniformOutput',false));
end
function text=codeText(ref),bytes=readBytes(ref);text=native2unicode(bytes.','UTF-8');assert(isequal(unicode2native(text,'UTF-8').',bytes));end
function bytes=readBytes(ref)
verify(ref);fid=fopen(ref.path,'rb');assert(fid>0);guard=onCleanup(@()fclose(fid));bytes=fread(fid,Inf,'*uint8');clear guard;
assert(numel(bytes)==ref.bytes&&strcmp(byteSHA(bytes),ref.sha256));verify(ref);
end
function digest=byteSHA(bytes),engine=java.security.MessageDigest.getInstance('SHA-256');engine.update(bytes);raw=typecast(engine.digest(),'uint8');digest=lower(reshape(dec2hex(raw,2).',1,[]));end
function z=loadBounded(ref,name),verify(ref);h=whos('-file',ref.path);assert(isscalar(h)&&strcmp(h.name,name)&&strcmp(h.class,'struct')&&isequal(h.size,[1 1])&&h.bytes<=256*1024^2&&ref.bytes<=8*1024^2);z=load(ref.path,name);verify(ref);end
function validLocator(v)
assert(ischar(v)&&isrow(v)&&~isempty(v)&&~contains(v,'\')&&~contains(v,':')&&~startsWith(v,'/'));
parts=strsplit(v,'/');assert(all(~cellfun(@isempty,parts))&&~any(ismember(parts,{'.','..'})),'ArtifactBank:Locator','Use an exact forward-slash relative locator.');
end
function postguard(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=id(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(strcmp(v.path,canonical(v.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(v.path).toPath())&&isequal(id(v.path),v),'ArtifactBank:SourceChanged','An exact source changed.');end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[paths,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(j),v=refs{j(k)};if k>1&&strcmp(paths{k},paths{k-1}),assert(isequal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
