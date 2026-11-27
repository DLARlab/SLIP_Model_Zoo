function [prepared,receipt]=PrepareRetainedArchiveSource_v3(manifestSource,storageSource,outputRoot,context)
% Materialize pinned Git archive bytes outside the clone for native readers.
% Git is read only; missing objects never trigger a fetch. The existing tree
% archive reader receives ordinary files and keeps all of its byte checks.
assert(nargin==4&&isa(context,'NumericalRunContext_v3'));context.check();
repo=canonical(fileparts(V3Root_v3(mfilename('fullpath'))));
methods={identity([mfilename('fullpath') '.m']),identity(which('RoundSHA256_v3')), ...
    identity(which('V3Root_v3')),identity(which('NumericalRunContext_v3'))};
verify(manifestSource);verify(storageSource);
assert(manifestSource.bytes<=8*1024^2&&storageSource.bytes<=1024^2,'GitArchive:Capacity','Archive declarations must be bounded.');
m=jsondecode(fileread(manifestSource.path));s=jsondecode(fileread(storageSource.path));
assert(strcmp(m.schema,'retained-file-tree-byte-archive-v1')&& ...
    isequal(sort(fieldnames(s)),sort({'schema';'pinned_commit';'manifest';'parts'}))&& ...
    strcmp(s.schema,'pinned-git-retained-archive-parts-v1'),'GitArchive:Schema','Use the explicit pinned archive descriptor.');
validOID(s.pinned_commit);validateRow(s.manifest);
assert(s.manifest.bytes==manifestSource.bytes&&strcmp(s.manifest.sha256,manifestSource.sha256), ...
    'GitArchive:ManifestIdentity','The descriptor must bind these exact original manifest bytes.');
parts=asCells(m.archive.parts);bindings=asCells(s.parts);
assert(numel(parts)>=1&&numel(parts)<=128&&numel(bindings)==numel(parts),'GitArchive:PartCount','Every ordered archive part needs one exact binding.');
for k=1:numel(parts)
    p=parts{k};b=bindings{k};validateRow(b);
    assert(strcmp(p.file,b.file)&&p.bytes==b.bytes&&strcmp(p.sha256,b.sha256)&&b.bytes<=48*1024^2, ...
        'GitArchive:PartIdentity','Part order, names, lengths and SHA-256 must match the original manifest.');
    local=fullfile(fileparts(manifestSource.path),p.file);
    if isfile(local)||isfolder(local),verify(struct('path',local,'bytes',p.bytes,'sha256',p.sha256));end
end
rows=[{s.manifest},bindings];
assert(numel(unique(lower(string(cellfun(@(v)v.file,rows,'UniformOutput',false)))))==numel(rows), ...
    'GitArchive:NameCollision','The prepared bundle needs unique portable filenames.');
outputRoot=char(outputRoot);
assert(strcmp(outputRoot,canonical(outputRoot))&&isfolder(fileparts(outputRoot))&&~isfile(outputRoot)&&~isfolder(outputRoot)&& ...
    ~java.nio.file.Files.isSymbolicLink(java.io.File(outputRoot).toPath())&&~inside(outputRoot,repo), ...
    'GitArchive:Output','Use a fresh canonical folder outside the repository.');
version=gitText(repo,{'--version'},context);
assert(strcmp(gitText(repo,{'rev-parse','--show-toplevel'},context),repo),'GitArchive:Repository','Git must resolve the current clone.');
assert(strcmp(gitText(repo,{'cat-file','-t',s.pinned_commit},context),'commit'),'GitArchive:Commit','The pinned object must be a commit.');
gitText(repo,{'merge-base','--is-ancestor',s.pinned_commit,'HEAD'},context);
for k=1:numel(rows)
    b=rows{k};actual=gitText(repo,{'rev-parse','--verify',[s.pinned_commit ':' b.repo_path]},context);
    assert(strcmp(actual,b.git_blob_oid),'GitArchive:BlobBinding','The pinned commit and exact path must select the declared blob.');
    assert(strcmp(gitText(repo,{'cat-file','-t',b.git_blob_oid},context),'blob'),'GitArchive:BlobType','Archive sources must be blobs.');
    assert(str2double(gitText(repo,{'cat-file','-s',b.git_blob_oid},context))==b.bytes, ...
        'GitArchive:BlobLength','The Git blob length must match its declaration.');
end
assert(mkdir(outputRoot));materialized=cell(size(rows));
for k=1:numel(rows)
    context.check();b=rows{k};target=fullfile(outputRoot,b.file);
    materialized{k}=gitBlob(repo,b,target,fullfile(outputRoot,'git-stderr.txt'),context);
end
stderr=fullfile(outputRoot,'git-stderr.txt');if isfile(stderr),delete(stderr);end
for k=1:numel(methods),verify(methods{k});end
verify(manifestSource);verify(storageSource);context.check();
native=RetainedTreeArchive_v3(struct('Action','methods'));
prepared=struct('manifest_source',materialized{1},'part_sources',{materialized(2:end)}, ...
    'source_files',{[{materialized{1}},materialized(2:end),native.sources]},'owned_folder',outputRoot);
receipt=struct('schema','pinned-git-exact-archive-source-preparation-v1','manifest_source',manifestSource, ...
    'storage_source',storageSource,'repository',repo,'pinned_commit',s.pinned_commit,'git_command','git', ...
    'git_version',version,'git_options',{{'--no-lazy-fetch','--no-optional-locks'}}, ...
    'bindings',{rows},'prepared_manifest',materialized{1},'prepared_parts',{materialized(2:end)}, ...
    'all_original_bytes_and_SHA256_verified',true,'git_writes',0,'fetches',0,'scientific_payloads_loaded',0, ...
    'source_retirements',0,'methods',{methods},'run_context',context.snapshot());
end

function text=gitText(repo,args,c)
p=startGit(repo,args,true);processGuard=onCleanup(@()p.destroy());
stream=p.getInputStream();streamGuard=onCleanup(@()stream.close());reader=java.nio.channels.Channels.newChannel(stream);
bytes=java.io.ByteArrayOutputStream();writer=java.nio.channels.Channels.newChannel(bytes);buffer=java.nio.ByteBuffer.allocate(4096);count=0;
while true
    c.check();buffer.clear();n=reader.read(buffer);if n<0,break,end;if n==0,continue,end
    count=count+double(n);assert(count<=64*1024,'GitArchive:GitOutput','Git metadata output exceeded its bound.');
    buffer.flip();while buffer.hasRemaining(),writer.write(buffer);end
end
status=p.waitFor();text=strtrim(native2unicode(typecast(bytes.toByteArray(),'uint8').','UTF-8'));
assert(status==0,'GitArchive:MissingObjects', ...
    'Read-only Git refused: %s. A full clone with the pinned objects and Git supporting --no-lazy-fetch is required; no fetch was attempted.',text);
clear streamGuard processGuard;
end

function ref=gitBlob(repo,b,target,stderr,c)
assert(~isfile(target)&&~isfolder(target)&&java.io.File(target).createNewFile(),'GitArchive:Overwrite','Never overwrite a prepared file.');
p=startGit(repo,{'cat-file','blob',b.git_blob_oid},false,stderr);processGuard=onCleanup(@()p.destroy());
stream=p.getInputStream();streamGuard=onCleanup(@()stream.close());reader=java.nio.channels.Channels.newChannel(stream);
out=java.io.FileOutputStream(target);outGuard=onCleanup(@()out.close());writer=out.getChannel();
buffer=java.nio.ByteBuffer.allocate(1024^2);digest=java.security.MessageDigest.getInstance('SHA-256');copied=0;
while true
    c.check();buffer.clear();n=reader.read(buffer);if n<0,break,end;if n==0,continue,end
    copied=copied+double(n);assert(copied<=b.bytes,'GitArchive:BlobLength','The streamed blob exceeded its declared length.');
    buffer.flip();digest.update(buffer);buffer.flip();while buffer.hasRemaining(),c.check();writer.write(buffer);end
end
status=p.waitFor();clear outGuard streamGuard processGuard;
assert(status==0,'GitArchive:MissingObjects','The pinned Git blob is unavailable. Use a full clone; no fetch was attempted.');
raw=typecast(digest.digest(),'uint8');sha=lower(reshape(dec2hex(raw,2).',1,[]));ref=identity(target);
assert(copied==b.bytes&&ref.bytes==b.bytes&&strcmp(sha,b.sha256)&&strcmp(ref.sha256,b.sha256), ...
    'GitArchive:BlobSHA','Every streamed blob byte must match its original length and SHA-256.');
end

function p=startGit(repo,args,merge,varargin)
command=java.util.ArrayList();command.add('git');command.add('--no-lazy-fetch');command.add('--no-optional-locks');
command.add('-C');command.add(repo);for k=1:numel(args),command.add(args{k});end
builder=java.lang.ProcessBuilder(command);builder.redirectErrorStream(merge);
env=builder.environment();env.put('GIT_OPTIONAL_LOCKS','0');env.put('GIT_NO_LAZY_FETCH','1');env.put('GIT_TERMINAL_PROMPT','0');
if ~merge,builder.redirectError(java.io.File(varargin{1}));end
try,p=builder.start();catch err,error('GitArchive:GitUnavailable','Cannot start read-only Git: %s',err.message);end
end
function validateRow(b)
assert(isstruct(b)&&isscalar(b)&&isequal(sort(fieldnames(b)),sort({'file';'repo_path';'git_blob_oid';'bytes';'sha256'})), ...
    'GitArchive:Binding','Use exact filename/path/blob/length/SHA bindings.');
validPath(b.file);assert(~contains(b.file,'/'),'GitArchive:PartName','Part filenames must have one path component.');validPath(b.repo_path);
validOID(b.git_blob_oid);assert(ischar(b.sha256)&&~isempty(regexp(b.sha256,'^[0-9a-f]{64}$','once'))&& ...
    isa(b.bytes,'double')&&isscalar(b.bytes)&&isfinite(b.bytes)&&b.bytes>=0&&b.bytes==fix(b.bytes)&&b.bytes<=48*1024^2, ...
    'GitArchive:Binding','Use a bounded integral byte count and complete SHA-256.');
end
function validPath(p)
assert(ischar(p)&&isrow(p)&&~isempty(p)&&~startsWith(p,'/')&&~contains(p,char(92))&&~contains(p,':'), ...
    'GitArchive:Path','Use a safe exact forward-slash relative path.');
pieces=strsplit(p,'/');
for k=1:numel(pieces)
    v=pieces{k};assert(~isempty(v)&&numel(v)<=100&&~ismember(v,{'.','..'})&& ...
        ~isempty(regexp(v,'^[A-Za-z0-9_. -]+$','once'))&&v(end)~='.'&&v(end)~=' '&& ...
        isempty(regexpi(v,'^(con|prn|aux|nul|com[1-9]|lpt[1-9])($|\.)','once')), ...
        'GitArchive:Path','Archive paths must use portable ordinary components.');
end
end
function validOID(s),assert(ischar(s)&&isrow(s)&&~isempty(regexp(s,'^([0-9a-f]{40}|[0-9a-f]{64})$','once')),'GitArchive:OID','Pin a complete Git object ID.');end
function v=asCells(v),if isstruct(v),v=num2cell(v);end;assert(iscell(v));v=reshape(v,1,[]);end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function yes=inside(p,r),if ispc,p=lower(p);r=lower(r);end;yes=strcmp(p,r)||startsWith(p,[r filesep]);end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir,'GitArchive:MissingFile','An exact ordinary source file is missing.');ref=struct('path',canonical(p),'bytes',d.bytes,'sha256',RoundSHA256_v3(p));end
function verify(ref),assert(strcmp(ref.path,canonical(ref.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath())&&isequal(identity(ref.path),ref),'GitArchive:SourceChanged','A pinned ordinary byte source changed.');end
