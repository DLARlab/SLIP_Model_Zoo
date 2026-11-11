function [file,receipt]=ResolveRetainedArtifact_v3(logicalPath,expectedSHA,manifestFile,manifestSHA)
% Resolve one exact retained artifact alias without changing legacy resolvers.
% Historical absolute paths are literal lookup keys, never paths to execute.
root=char(java.io.File(V3Root_v3(mfilename('fullpath'))).getCanonicalPath());
assert(nargin==4,'RetainedArtifact:Arguments','An exact alias, artifact SHA, manifest and manifest SHA are required.');
logicalPath=scalarText(logicalPath);manifestFile=scalarText(manifestFile);validSHA(expectedSHA);validSHA(manifestSHA);
assert(strcmp(manifestFile,canonical(manifestFile))&&startsWith(manifestFile,[root filesep])&&isfile(manifestFile)&& ...
 ~java.nio.file.Files.isSymbolicLink(java.io.File(manifestFile).toPath()),'RetainedArtifact:ManifestPath','Use one literal in-v3 canonical manifest.');
assert(strcmp(RoundSHA256_v3(manifestFile),manifestSHA),'RetainedArtifact:ManifestSHA','The caller-pinned manifest changed.');
manifestInfo=dir(manifestFile);assert(isscalar(manifestInfo)&&manifestInfo.bytes<=8*1024^2,'RetainedArtifact:ManifestCap','The declared location manifest is bounded.');
manifest=jsondecode(fileread(manifestFile));keys={'schema';'historical_v3_root';'records'};
assert(isstruct(manifest)&&isscalar(manifest)&&isequal(sort(fieldnames(manifest)),sort(keys))&& ...
 strcmp(manifest.schema,'retained-artifact-exact-byte-locations-v1'),'RetainedArtifact:Schema','Use the explicit artifact-byte location protocol.');
historicalRoot=slash(scalarText(manifest.historical_v3_root));assert(startsWith(historicalRoot,'/')&&~endsWith(historicalRoot,'/'));
records=manifest.records;if isstruct(records),records=num2cell(records);end
assert(iscell(records)&&numel(records)>=1&&numel(records)<=4096,'RetainedArtifact:Rows','Use a finite nonempty exact record set.');
allKeys={};keyRows=[];targets=cell(size(records));rowKeys={'old_v3_relative_path';'new_v3_relative_path';'bytes';'sha256'};
for recordIndex=1:numel(records)
 record=records{recordIndex};assert(isstruct(record)&&isscalar(record)&&isequal(sort(fieldnames(record)),sort(rowKeys)), ...
  'RetainedArtifact:Record','Unknown location record fields refuse.');
 old=relative(record.old_v3_relative_path,false);target=relative(record.new_v3_relative_path,true);validSHA(record.sha256);
 assert(isa(record.bytes,'double')&&isscalar(record.bytes)&&isfinite(record.bytes)&&record.bytes>=0&&record.bytes==fix(record.bytes)&&record.bytes<=flintmax);
 targets{recordIndex}=target;
 aliases={old,['SLIP_Quadruped_v3/' old],[historicalRoot '/' old],target,['SLIP_Quadruped_v3/' target]};
 aliases=unique(aliases,'stable');allKeys=[allKeys,aliases];keyRows=[keyRows,repmat(recordIndex,1,numel(aliases))]; %#ok<AGROW>
end
assert(numel(unique(lower(string(allKeys))))==numel(allKeys)&&numel(unique(lower(string(targets))))==numel(targets), ...
 'RetainedArtifact:Ambiguous','Duplicate or case-colliding aliases and destinations refuse.');
request=slash(logicalPath);at=find(strcmp(request,allKeys));
assert(isscalar(at),'RetainedArtifact:UnknownAlias','Only a complete declared exact alias may resolve; basename and substring fallbacks are prohibited.');
record=records{keyRows(at)};assert(strcmp(expectedSHA,record.sha256),'RetainedArtifact:ExpectedSHA','The requested historical bytes differ.');
file=fullfile(root,strrep(record.new_v3_relative_path,'/',filesep));
assert(strcmp(file,canonical(file))&&startsWith(file,[root filesep])&&isfile(file)&& ...
 ~java.nio.file.Files.isSymbolicLink(java.io.File(file).toPath()),'RetainedArtifact:TargetPath','A relocated byte source must exist literally inside v3 without symlink aliases.');
info=dir(file);assert(isscalar(info)&&~info.isdir&&info.bytes==record.bytes&&strcmp(RoundSHA256_v3(file),expectedSHA), ...
 'RetainedArtifact:ArtifactSHA','The current artifact must retain every original byte.');
assert(strcmp(RoundSHA256_v3(manifestFile),manifestSHA),'RetainedArtifact:Changed','The pinned manifest changed during resolution.');
receipt=struct('schema','retained-artifact-exact-byte-resolution-v1','requested_literal_alias',logicalPath, ...
 'historical_v3_root',manifest.historical_v3_root,'old_v3_relative_path',record.old_v3_relative_path, ...
 'current_v3_relative_path',record.new_v3_relative_path,'read_path',file,'bytes',record.bytes,'sha256',expectedSHA, ...
 'manifest_source',struct('path',manifestFile,'bytes',manifestInfo.bytes,'sha256',manifestSHA), ...
 'exact_bytes_verified',true,'historical_embedded_paths_rewritten',false,'scientific_requalification_claimed',false, ...
 'legacy_V3Path_locations_or_C1_runtime_epoch_modified',false);
end
function p=relative(p,portable)
p=scalarText(p);assert(strcmp(p,slash(p))&&~startsWith(p,'/')&&~contains(p,':'),'RetainedArtifact:Relative','Manifest locations must be repository-relative slash paths.');
parts=strsplit(p,'/');assert(all(~cellfun(@isempty,parts))&&~any(ismember(parts,{'.','..'})), ...
 'RetainedArtifact:Traversal','Empty and dot path components refuse.');
if portable
 assert(all(cellfun(@(v)numel(v)<=100,parts))&&numel(['D:\SLIP_Model_Zoo\SLIP_Quadruped_v3\' strrep(p,'/','\')])<=220, ...
  'RetainedArtifact:PortableLength','Current audit paths fit the declared Windows checkout without long-path settings.');
 for k=1:numel(parts)
  assert(isempty(regexp(parts{k},'[<>:"|?*\x00-\x1f]','once'))&&~ismember(parts{k}(end),[' ' '.'])&& ...
   isempty(regexpi(parts{k},'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\..*)?$','once')), ...
   'RetainedArtifact:PortableName','Windows-reserved artifact names refuse.');
 end
end
end
function v=scalarText(v),assert((ischar(v)&&isrow(v)&&~isempty(v))||(isstring(v)&&isscalar(v)&&~ismissing(v)&&strlength(v)>0));v=char(v);end
function validSHA(v),assert(ischar(v)&&isrow(v)&&~isempty(regexp(v,'^[0-9a-f]{64}$','once')),'RetainedArtifact:SHA','Use a caller-pinned lowercase SHA-256.');end
function p=slash(p),p=strrep(p,'\','/');end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
