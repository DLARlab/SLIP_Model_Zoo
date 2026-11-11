function result=RetainedTreeArchive_v3(o)
% Restore exact file containers from a finite manifest; never load MAT data.
% join also reads the existing opaque-byte-archive-v1 part convention.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);methods=methodSources();
assert(isstruct(o)&&isscalar(o)&&isfield(o,'Action'));
if strcmp(o.Action,'methods'),result=struct('sources',{methods},'payloads_decoded',0);return,end
c=o.RunContext;c.check();
if strcmp(o.Action,'join')
    assert(isequal(sort(fieldnames(o)),sort({'Action';'RunContext';'Parts';'ExpectedBytes';'ExpectedSHA256';'OutputFile';'SourceFiles'})));
    inputs=uniqueRefs([reshape(o.Parts,1,[]),methods]);assert(isequal(inputs,uniqueRefs(o.SourceFiles)));
    verifyAll(inputs,c);file=joinParts(o.Parts,o.ExpectedBytes,o.ExpectedSHA256,o.OutputFile,c);
    verifyAll(inputs,c);result=struct('schema','exact-file-part-join-v1','file',file,'parts',{o.Parts}, ...
        'original_byte_length_and_SHA256_equal',true,'payloads_decoded',0,'source_retirements',0,'methods',{methods},'run_context',c.snapshot());return
end
assert(strcmp(o.Action,'restore')&&isequal(sort(fieldnames(o)), ...
    sort({'Action';'RunContext';'ManifestSource';'OutputRoot';'SourceFiles'})));
verify(o.ManifestSource);assert(o.ManifestSource.bytes<=8*1024^2);
manifest=jsondecode(fileread(o.ManifestSource.path));
assert(strcmp(manifest.schema,'retained-file-tree-byte-archive-v1')&&strcmp(manifest.archive.codec,'xz'), ...
    'TreeArchive:Schema','Use the explicit exact-byte tree archive protocol.');
files=asCells(manifest.files);parts=asCells(manifest.archive.parts);archive=manifest.archive;
assert(numel(files)>=1&&numel(files)<=4096&&numel(parts)>=1&&numel(parts)<=128);
root=canonical(o.OutputRoot);assert(strcmp(root,o.OutputRoot)&&isfolder(fileparts(root))&&~isfolder(root)&&~isfile(root)&& ...
    ~java.nio.file.Files.isSymbolicLink(java.io.File(root).toPath()),'TreeArchive:Output','Use a fresh canonical restore directory.');
assert(~inside(root,canonical(fileparts(r))),'TreeArchive:ExternalCache','Restore outside the repository so caches do not enlarge it.');
names=cell(1,numel(files));total=0;
for k=1:numel(files)
    f=files{k};assert(isequal(sort(fieldnames(f)),sort({'relative_path';'bytes';'sha256'})));
    validMember(f.relative_path);validLength(f.bytes);validSHA(f.sha256);names{k}=f.relative_path;total=total+f.bytes;
    target=fullfile(root,strrep(f.relative_path,'/',filesep));
    assert(utf16Units(target)<=220,'TreeArchive:PortablePath','The registered restore directory and member path must fit220 UTF-16 units.');
end
assert(numel(unique(lower(string(names))))==numel(names),'TreeArchive:NameCollision','Duplicate or case-colliding members refuse.');
validLength(archive.tar_bytes);validSHA(archive.tar_sha256);validLength(archive.compressed_bytes);validSHA(archive.compressed_sha256);
assert(total<=8*1024^3&&archive.tar_bytes>=total&&archive.tar_bytes<=total+16*1024^2&& ...
    archive.decoder_memory_MiB>=1&&archive.decoder_memory_MiB<=512&&archive.decoder_memory_MiB==fix(archive.decoder_memory_MiB));
partRefs=cell(size(parts));partNames=cell(size(parts));base=fileparts(o.ManifestSource.path);
for k=1:numel(parts)
    p=parts{k};assert(isequal(sort(fieldnames(p)),sort({'file';'bytes';'sha256'})));
    validMember(p.file);assert(~contains(p.file,'/')&&p.bytes<=48*1024^2);validLength(p.bytes);validSHA(p.sha256);
    file=fullfile(base,p.file);partRefs{k}=struct('path',canonical(file),'bytes',p.bytes,'sha256',p.sha256);partNames{k}=p.file;
    assert(strcmp(partRefs{k}.path,file),'TreeArchive:PartPath','Archive parts must be ordinary files beside the manifest.');
end
assert(numel(unique(lower(string(partNames))))==numel(parts)&&sum(cellfun(@(v)v.bytes,partRefs))==archive.compressed_bytes);
inputs=uniqueRefs([{o.ManifestSource},partRefs,methods]);assert(isequal(inputs,uniqueRefs(o.SourceFiles)));
verifyAll(inputs,c);work=canonical(tempname(fileparts(root)));mkdir(work);
fprintf('RETAINED_TREE_RESTORE_WORK %s\n',work);
compressed=joinParts(partRefs,archive.compressed_bytes,archive.compressed_sha256,fullfile(work,'archive.xz'),c);
decoded=ExactXZBytes_v3(struct('Action','decode','RunContext',c,'Source',compressed,'OutputFile',fullfile(work,'archive.tar'), ...
    'MaximumOutputBytes',archive.tar_bytes,'MemoryLimitMiB',double(archive.decoder_memory_MiB), ...
    'ExpectedBytes',archive.tar_bytes,'ExpectedSHA256',archive.tar_sha256));
mkdir(root);stream=java.io.FileInputStream(decoded.output.path);streamGuard=onCleanup(@()stream.close());
try,tarStream=javaObject('org.apache.commons.compress.archivers.tar.TarArchiveInputStream',stream);
catch err
    if ~contains(err.message,'org.apache.commons.compress.archivers.tar.TarArchiveInputStream'),rethrow(err),end
    javaaddpath(tarDependency());tarStream=javaObject('org.apache.commons.compress.archivers.tar.TarArchiveInputStream',stream);
end
tarGuard=onCleanup(@()tarStream.close());
loadedJar=canonical(char(java.io.File(tarStream.getClass().getProtectionDomain().getCodeSource().getLocation().toURI()).getPath()));
assert(strcmp(loadedJar,canonical(tarDependency()))&&any(cellfun(@(v)strcmp(v.path,loadedJar),methods)), ...
    'TreeArchive:TarEpoch','The actual MATLAB-distributed TAR reader must match its registered method epoch.');
lookup=containers.Map(names,1:numel(names));seen=false(size(names));restored=cell(size(names));
channel=java.nio.channels.Channels.newChannel(tarStream);buffer=java.nio.ByteBuffer.allocate(1024^2);
while true
    c.check();entry=tarStream.getNextTarEntry();if isempty(entry),break,end
    name=char(entry.getName());validMember(name);
    assert(entry.isFile()&&~entry.isLink()&&~entry.isSymbolicLink()&&isKey(lookup,name), ...
        'TreeArchive:UnexpectedEntry','Only exact declared regular-file entries may be restored.');
    at=lookup(name);expected=files{at};assert(~seen(at)&&double(entry.getSize())==expected.bytes,'TreeArchive:EntryIdentity','Member count, names and sizes must match exactly.');
    target=fullfile(root,strrep(name,'/',filesep));parent=fileparts(target);if ~isfolder(parent),mkdir(parent);end
    assert(strcmp(canonical(target),target)&&inside(target,root)&&~isfile(target)&&~isfolder(target), ...
        'TreeArchive:Target','No existing file, symlink or path escape may be replaced.');
    temp=fullfile(work,'entry.bin');reserve(temp);out=java.io.FileOutputStream(temp);outGuard=onCleanup(@()out.close());writer=out.getChannel();
    digest=java.security.MessageDigest.getInstance('SHA-256');copied=0;
    while true
        c.check();buffer.clear();count=channel.read(buffer);if count<0,break,end;if count==0,continue,end
        assert(copied+double(count)<=expected.bytes,'TreeArchive:EntryCapacity','A member cannot exceed its declared original length.');
        buffer.flip();digest.update(buffer);buffer.flip();while buffer.hasRemaining(),c.check();writer.write(buffer);end
        copied=copied+double(count);
    end
    clear outGuard;
    assert(copied==expected.bytes&&strcmp(hexDigest(digest),expected.sha256),'TreeArchive:EntrySHA','Every original member byte must match.');
    actual=identity(temp);assert(actual.bytes==expected.bytes&&strcmp(actual.sha256,expected.sha256));
    assert(movefile(temp,target));restored{at}=struct('relative_path',name,'source',identity(target),'exact_original_bytes_restored',true);seen(at)=true;
end
clear tarGuard streamGuard;
assert(all(seen),'TreeArchive:MissingEntry','Every declared original member must be present.');
listing=dir(fullfile(root,'**','*'));listing=listing(~[listing.isdir]);assert(numel(listing)==numel(files));
for k=1:numel(restored),c.check();verify(restored{k}.source);end
verifyAll(inputs,c);
result=struct('schema','verified-retained-file-tree-exact-byte-restore-v1','manifest_source',o.ManifestSource, ...
    'output_root',root,'restored_files',{restored},'file_count',numel(files),'original_named_bytes',total, ...
    'all_original_file_bytes_and_tree_membership_equal',true,'archive_part_sources',{partRefs},'byte_decoder_receipt',decoded, ...
    'temporary_joined_XZ_and_decoded_TAR_removed_after_verified_restore',true, ...
    'original_root_is_historical_metadata',true,'scientific_MAT_or_JSON_payloads_loaded',0,'source_retirements',0, ...
    'filesystem_permissions_or_original_runtime_restored',false,'actual_platform',computer,'Windows_execution_claimed',false, ...
    'methods',{methods},'run_context',c.snapshot());
delete(compressed.path);delete(decoded.output.path);rmdir(work);
fprintf('RETAINED_TREE_EXACT_BYTE_RESTORE_GREEN files%d originalBytes%.0f payloadLoads0 retirements0\n',numel(files),total);
end

function file=joinParts(parts,expectedBytes,expectedSHA,target,c)
assert(iscell(parts)&&isrow(parts)&&~isempty(parts)&&numel(parts)<=128);validLength(expectedBytes);validSHA(expectedSHA);
assert(sum(cellfun(@(v)v.bytes,parts))==expectedBytes);targetCanonical=canonical(target);
assert(strcmp(target,targetCanonical)&&isfolder(fileparts(target))&&~isfile(target)&&~isfolder(target));reserve(target);
fid=fopen(target,'wb');assert(fid>0);outputGuard=onCleanup(@()fclose(fid));digest=java.security.MessageDigest.getInstance('SHA-256');written=0;
for k=1:numel(parts)
    c.check();ref=parts{k};verify(ref);assert(ref.bytes<=48*1024^2);input=fopen(ref.path,'rb');assert(input>0);inputGuard=onCleanup(@()fclose(input));readCount=0;
    while true
        c.check();bytes=fread(input,1024^2,'*uint8');if isempty(bytes),break,end
        assert(written+numel(bytes)<=expectedBytes&&fwrite(fid,bytes,'uint8')==numel(bytes));
        digest.update(bytes);written=written+numel(bytes);readCount=readCount+numel(bytes);
    end
    clear inputGuard;assert(readCount==ref.bytes);verify(ref);
end
clear outputGuard;file=identity(target);
assert(written==expectedBytes&&file.bytes==expectedBytes&&strcmp(hexDigest(digest),expectedSHA)&&strcmp(file.sha256,expectedSHA), ...
    'TreeArchive:JoinedIdentity','The complete joined original length and SHA-256 must match.');
end
function refs=methodSources()
meta=ExactXZBytes_v3(struct('Action','methods'));
refs=uniqueRefs([{identity([mfilename('fullpath') '.m']),identity(tarDependency())},meta.sources]);
end
function path=tarDependency(),path=canonical(fullfile(matlabroot,'java','jarext','commons-compress.jar'));end
function reserve(file),assert(~isfile(file)&&~isfolder(file)&&~java.nio.file.Files.isSymbolicLink(java.io.File(file).toPath())&&java.io.File(file).createNewFile(),'TreeArchive:Overwrite','Never overwrite an existing output.');end
function validMember(name)
assert(ischar(name)&&isrow(name)&&~isempty(name)&&~startsWith(name,'/')&&~contains(name,char(92))&&~contains(name,':'), ...
    'TreeArchive:MemberPath','Use an exact safe forward-slash relative member path.');
parts=strsplit(name,'/');assert(all(~cellfun(@isempty,parts))&&~any(ismember(parts,{'.','..'})), ...
    'TreeArchive:MemberPath','Empty and dot path segments are refused.');
for k=1:numel(parts)
    p=parts{k};assert(numel(p)<=100&&~isempty(regexp(p,'^[A-Za-z0-9_. -]+$','once'))&&p(end)~='.'&&p(end)~=' '&& ...
        isempty(regexpi(p,'^(con|prn|aux|nul|com[1-9]|lpt[1-9])($|\.)','once')),'TreeArchive:PortableMember','Member components must use portable ASCII names of at most100 characters.');
end
end
function validLength(n),assert(isa(n,'double')&&isscalar(n)&&isfinite(n)&&n>=0&&n==fix(n)&&n<=8*1024^3,'TreeArchive:Length','Register an integer byte length of at most8 GiB.');end
function validSHA(s),assert(ischar(s)&&~isempty(regexp(s,'^[0-9a-f]{64}$','once')),'TreeArchive:SHA','Register the exact SHA-256.');end
function n=utf16Units(s),n=numel(unicode2native(s,'UTF-16LE'))/2;end
function yes=inside(path,base),if ispc,path=lower(path);base=lower(base);end;yes=strcmp(path,base)||startsWith(path,[base filesep]);end
function values=asCells(values),if isstruct(values),values=reshape(num2cell(values),1,[]);else,assert(iscell(values));values=reshape(values,1,[]);end,end
function digest=hexDigest(engine),raw=typecast(engine.digest(),'uint8');digest=lower(reshape(dec2hex(raw,2).',1,[]));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(strcmp(ref.path,canonical(ref.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath())&&isequal(identity(ref.path),ref),'TreeArchive:Changed','An exact file or method changed.');end
function verifyAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=reshape(order,1,[]),v=refs{k};if ~isempty(out)&&strcmp(v.path,out{end}.path),assert(isequaln(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
