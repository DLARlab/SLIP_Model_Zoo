function [file,receipt]=ResolveRetainedTreeArtifact_v3(logicalPath,expectedSHA,manifestSource,cacheRoot,context)
% Resolve exact historical aliases to byte-verified external archive caches.
assert(nargin==5&&isa(context,'NumericalRunContext_v3'));context.check();
r=canonical(V3Root_v3(mfilename('fullpath')));self=identity([mfilename('fullpath') '.m']);
assert(ischar(logicalPath)&&isrow(logicalPath)&&~isempty(logicalPath));validSHA(expectedSHA);verify(manifestSource);
assert(manifestSource.bytes<=8*1024^2&&~java.nio.file.Files.isSymbolicLink(java.io.File(manifestSource.path).toPath()));
m=jsondecode(fileread(manifestSource.path));assert(strcmp(m.schema,'retained-file-tree-byte-archive-v1'));
files=asCells(m.files);assert(numel(files)>=1&&numel(files)<=4096);
base=slash(m.original_relative_root);historical=slash(m.original_source_root);
assert((strcmp(base,'SLIP_Quadruped_v3')||startsWith(base,'SLIP_Quadruped_v3/'))&& ...
 ~endsWith(base,'/')&&startsWith(historical,'/')&&~endsWith(historical,'/'));
aliases={};rows=[];
for k=1:numel(files)
 relative=files{k}.relative_path;assert(ischar(relative)&&isrow(relative)&&~isempty(relative)&& ...
  ~startsWith(relative,'/')&&~contains(relative,'\')&&~contains(relative,':'));
 pieces=strsplit(relative,'/');assert(all(~cellfun(@isempty,pieces))&&~any(ismember(pieces,{'.','..'})));
 path=[base '/' relative];keys={path,path(numel('SLIP_Quadruped_v3/')+1:end),[historical '/' relative]};
 aliases=[aliases,keys];rows=[rows,repmat(k,1,3)]; %#ok<AGROW>
end
assert(numel(unique(lower(string(aliases))))==numel(aliases),'TreeArtifact:AmbiguousAlias','Aliases must identify one declared original member.');
at=find(strcmp(slash(logicalPath),aliases));assert(isscalar(at),'TreeArtifact:UnknownAlias','Use one complete declared original path; no basename fallback.');
record=files{rows(at)};assert(strcmp(record.sha256,expectedSHA),'TreeArtifact:ExpectedSHA','The requested original SHA must match its declaration.');
assert(strcmp(cacheRoot,canonical(cacheRoot))&&~startsWith(cacheRoot,[fileparts(r) filesep])&& ...
 ~strcmp(cacheRoot,fileparts(r))&&~java.nio.file.Files.isSymbolicLink(java.io.File(cacheRoot).toPath()),'TreeArtifact:CacheRoot','Use a canonical cache outside the repository.');
restoredNow=false;restoration=struct();preparation=struct();
if ~isfolder(cacheRoot)
 assert(~isfile(cacheRoot)&&isfolder(fileparts(cacheRoot)),'TreeArtifact:CacheRoot','Use a fresh directory under an existing parent.');
 parts=asCells(m.archive.parts);sources={manifestSource};missing=false;
 for k=1:numel(parts)
  p=parts{k};source=struct('path',fullfile(fileparts(manifestSource.path),p.file),'bytes',p.bytes,'sha256',p.sha256);
  if isfile(source.path)||isfolder(source.path),verify(source);else,missing=true;end
  sources{end+1}=source; %#ok<AGROW>
 end
 restoreManifest=manifestSource;
 if missing
  locator=fullfile(fileparts(manifestSource.path),'git-parts.json');
  assert(isfile(locator),'TreeArtifact:MissingArchiveParts', ...
   'Archive parts are missing and no pinned Git descriptor is present. Use the complete ordinary bank or a full Git clone.');
  storageSource=identity(locator);stage=canonical(tempname(fileparts(cacheRoot)));
  [prepared,preparation]=PrepareRetainedArchiveSource_v3(manifestSource,storageSource,stage,context);
  restoreManifest=prepared.manifest_source;sources=prepared.source_files;
 else
  meta=RetainedTreeArchive_v3(struct('Action','methods'));sources=[sources,meta.sources];
 end
 restoration=RetainedTreeArchive_v3(struct('Action','restore','RunContext',context,'ManifestSource',restoreManifest, ...
  'OutputRoot',cacheRoot,'SourceFiles',{sources}));restoredNow=true;
 if missing
  verify(storageSource);rmdir(prepared.owned_folder,'s');
  preparation.owned_prepared_folder_removed_after_native_postguards=true;
 end
end
file=fullfile(cacheRoot,strrep(record.relative_path,'/',filesep));
assert(strcmp(file,canonical(file))&&startsWith(file,[cacheRoot filesep])&&isfile(file)&& ...
 ~java.nio.file.Files.isSymbolicLink(java.io.File(file).toPath()),'TreeArtifact:MissingCacheMember','A partial cache is preserved; missing members are not silently overwritten.');
actual=identity(file);assert(actual.bytes==record.bytes&&strcmp(actual.sha256,expectedSHA),'TreeArtifact:ArtifactSHA','Cached bytes must match the complete original container.');
verify(manifestSource);verify(self);context.check();
receipt=struct('schema','retained-tree-exact-original-path-and-byte-resolution-v1','requested_literal_alias',logicalPath, ...
 'manifest_source',manifestSource,'original_relative_path',[base '/' record.relative_path], ...
 'read_path',file,'restored_source',actual,'original_container_bytes_verified',true,'restored_now',restoredNow, ...
 'restoration',restoration,'archive_source_preparation',preparation, ...
 'existing_cache_hit_does_not_recheck_unused_compressed_parts',~restoredNow, ...
 'historical_embedded_paths_rewritten',false,'scientific_requalification_claimed',false,'resolver_source',self);
end
function v=asCells(v),if iscell(v),v=reshape(v,1,[]);else,assert(isstruct(v));v=reshape(num2cell(v),1,[]);end,end
function p=slash(p),p=strrep(p,'\','/');end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function validSHA(v),assert(ischar(v)&&isrow(v)&&~isempty(regexp(v,'^[0-9a-f]{64}$','once')));end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'bytes',d.bytes,'sha256',RoundSHA256_v3(p));end
function verify(ref),actual=identity(ref.path);assert(strcmp(actual.path,ref.path)&&actual.bytes==ref.bytes&&strcmp(actual.sha256,ref.sha256),'TreeArtifact:Changed','A pinned byte source changed.');end
