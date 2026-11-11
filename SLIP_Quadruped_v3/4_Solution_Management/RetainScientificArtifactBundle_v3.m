function placement=RetainScientificArtifactBundle_v3(o)
%RETAINSCIENTIFICARTIFACTBUNDLE_V3 Exact byte custody of declared artifacts.
% Qualification belongs to the retained source-time audits. This function
% copies their exact bytes and creates no scientific or retirement decision.
required={'RunContext','Files','OutputFolder','AllowedRoot','MaximumPayloadBytes', ...
    'MaximumMetadataBytes','FutureClosureReserveBytes','Qualification','SourceFiles'};
assert(isequal(sort(fieldnames(o)),sort(required(:))));
c=o.RunContext;c.check();root=canonical(o.AllowedRoot);out=canonical(o.OutputFolder);
assert(isfolder(root)&&startsWith(out,[root filesep])&&~isfolder(out));
assert(iscell(o.Files)&&~isempty(o.Files)&&isstruct(o.Qualification)&&isscalar(o.Qualification));
assert(all(isfinite([o.MaximumPayloadBytes,o.MaximumMetadataBytes,o.FutureClosureReserveBytes]))&& ...
    o.MaximumPayloadBytes>0&&o.MaximumMetadataBytes>0&&o.FutureClosureReserveBytes>=0);
methods=cellfun(@(n)identity(which(n)),{mfilename,'C1ScientificDigest_v3','RoundSHA256_v3'},'UniformOutput',false);
sources=cell(1,numel(o.Files));names=sources;payloadBytes=0;authorityBytes=0;
for k=1:numel(o.Files)
    f=o.Files{k};assert(isequal(sort(fieldnames(f)),sort({'source';'name';'kind'})));
    assert(ischar(f.name)&&isrow(f.name)&&~isempty(regexp(f.name,'^[A-Za-z0-9][A-Za-z0-9_.-]*$','once'))&& ...
        ~ismember(lower(f.name),{'placement.mat','readme.md','actual_placement_closed.mat'}));
    assert(ismember(f.kind,{'payload','authority'}));verify(f.source);sources{k}=f.source;names{k}=f.name;
    if strcmp(f.kind,'payload'),payloadBytes=payloadBytes+f.source.bytes;else,authorityBytes=authorityBytes+f.source.bytes;end
end
assert(numel(unique(lower(string(names))))==numel(names)&&payloadBytes<=o.MaximumPayloadBytes&&authorityBytes<=o.MaximumMetadataBytes);
reads=uniqueRefs([sources,methods]);assert(equal(reads,uniqueRefs(o.SourceFiles)), ...
    'ArtifactRetention:Readset','Register every exact byte source and method.');
mkdir(out);copies=cell(1,numel(o.Files));
for k=1:numel(o.Files)
    c.check();f=o.Files{k};target=fullfile(out,f.name);assert(copyfile(f.source.path,target));
    kept=identity(target);assert(kept.bytes==f.source.bytes&&strcmp(kept.sha256,f.source.sha256));
    copies{k}=struct('original',f.source,'durable',kept,'kind',f.kind,'relative_name',f.name);
end
texts=cellfun(@(v)struct('source',v,'literal_UTF8_source',fileread(v.path)),methods,'UniformOutput',false);
placement=struct('schema','declared-scientific-artifact-exact-byte-custody-v1','copies',{copies}, ...
    'literal_caller_qualification_scope',o.Qualification,'source_time_audit_interpreted_or_upgraded',false, ...
    'all_declared_bytes_and_SHA256_equal',true,'scientific_payload_loaded_or_reprojected',false, ...
    'new_qualification_edge_endpoint_or_retirement_created',false, ...
    'actual_payload_bytes',payloadBytes,'maximum_payload_bytes',o.MaximumPayloadBytes, ...
    'maximum_metadata_bytes',o.MaximumMetadataBytes,'future_own_closure_reserved_bytes',o.FutureClosureReserveBytes, ...
    'actual_own_closure_copy_and_complete_metadata_accounting_still_required',true, ...
    'methods',{methods},'literal_method_sources',{texts},'run_context',c.snapshot());
file=fullfile(out,'placement.mat');save(file,'placement','-v7');
for k=1:2,z=load(file,'placement');assert(equal(z.placement,placement));end
readme=fullfile(out,'README.md');fid=fopen(readme,'w');assert(fid>0);closer=onCleanup(@()fclose(fid));
fprintf(fid,['# Scientific artifact byte custody\n\n' ...
    'placement.mat records every exact source/destination byte identity, the retained source-time qualification scope and method texts. Payloads and their authority files retain their original formats and flags. Historical source paths identify provenance; durable paths and relative names identify the current files.\n\n' ...
    'This operation copies bytes and checks hashes. It does not rerun or upgrade scientific qualification, decode the payload, create graph edges or authorize raw retirement. The actual placement closure must be copied and counted against the declared aggregate metadata allocation before a later retirement.\n']);clear closer;
metadataBytes=authorityBytes+identity(file).bytes+identity(readme).bytes;
assert(metadataBytes+o.FutureClosureReserveBytes<=o.MaximumMetadataBytes, ...
    'ArtifactRetention:MetadataCap','Keep all artifacts and original sources on allocation refusal.');
for k=1:numel(reads),c.check();verify(reads{k});end
for k=1:numel(copies),verify(copies{k}.durable);end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('SCIENTIFIC_ARTIFACT_BYTE_CUSTODY_GREEN payload%d metadataPlusReserve%d scienceRerun0 retirement0\n', ...
    payloadBytes,metadataBytes+o.FutureClosureReserveBytes);
end
function refs=uniqueRefs(refs)
refs=reshape(refs,1,[]);[~,j]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(j);out={};
for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(isequal(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end
refs=out;
end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=identity(file),d=dir(file);assert(isscalar(d)&&~d.isdir);v=struct('path',canonical(file),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function verify(v),assert(isequal(identity(v.path),v),'ArtifactRetention:Changed','A declared source, authority or method changed.');end
