function audit=AuditRetainedTreeArchive_v3(o)
% Verify every restored original container byte without loading its payload.
meta=RetainedTreeArchive_v3(struct('Action','methods'));
methods=uniqueRefs([meta.sources,{identity([mfilename('fullpath') '.m']),identity(which('C1ScientificDigest_v3')), ...
 identity(which('ResolveRetainedTreeArtifact_v3'))}]);
if strcmp(o.Action,'methods'),audit=struct('sources',{methods});return,end
assert(strcmp(o.Action,'audit'));c=o.RunContext;c.check();
required={'Action';'RunContext';'ManifestSource';'OriginalRoot';'RestoreRoot';'OutputFile';'SourceFiles';'CallerSource'};
assert(isequal(sort(fieldnames(o)),sort(required))&&~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile)));
verify(o.ManifestSource);assert(o.ManifestSource.bytes<=8*1024^2);
manifest=jsondecode(fileread(o.ManifestSource.path));
assert(strcmp(manifest.schema,'retained-file-tree-byte-archive-v1')&&strcmp(manifest.original_source_root,o.OriginalRoot)&& ...
 strcmp(canonical(o.OriginalRoot),o.OriginalRoot)&&isfolder(o.OriginalRoot));
files=asCells(manifest.files);parts=asCells(manifest.archive.parts);assert(numel(files)>=1&&numel(files)<=4096);
originals=cell(1,numel(files));partRefs=cell(1,numel(parts));
for k=1:numel(files)
 f=files{k};path=fullfile(o.OriginalRoot,strrep(f.relative_path,'/',filesep));
 assert(strcmp(canonical(path),path)&&startsWith(path,[o.OriginalRoot filesep])&&~java.nio.file.Files.isSymbolicLink(java.io.File(path).toPath()));
 originals{k}=struct('path',path,'bytes',f.bytes,'sha256',f.sha256);verify(originals{k});
end
for k=1:numel(parts)
 p=parts{k};path=fullfile(fileparts(o.ManifestSource.path),p.file);assert(strcmp(canonical(path),path));
 partRefs{k}=struct('path',path,'bytes',p.bytes,'sha256',p.sha256);verify(partRefs{k});
end
reads=uniqueRefs([{o.ManifestSource,o.CallerSource},originals,partRefs,methods]);
assert(isequal(reads,uniqueRefs(o.SourceFiles)),'TreeArchiveAudit:Readset','Register every original container, archive part and method.');guards(reads,c);
restoreReads=uniqueRefs([{o.ManifestSource},partRefs,meta.sources]);
restored=RetainedTreeArchive_v3(struct('Action','restore','RunContext',c,'ManifestSource',o.ManifestSource, ...
 'OutputRoot',o.RestoreRoot,'SourceFiles',{restoreReads}));
assert(restored.all_original_file_bytes_and_tree_membership_equal&&restored.file_count==numel(originals));
comparisons=cell(numel(originals),1);
for k=1:numel(originals)
 c.check();verify(originals{k});back=restored.restored_files{k};verify(back.source);
 assert(strcmp(back.relative_path,files{k}.relative_path)&&originals{k}.bytes==back.source.bytes&& ...
  strcmp(originals{k}.sha256,back.source.sha256));
 comparisons{k}=struct('original',originals{k},'restored',back.source,'all_original_container_bytes_equal',true);
 aliases={[manifest.original_relative_root '/' files{k}.relative_path],originals{k}.path};
 for alias=1:numel(aliases)
  [resolved,binding]=ResolveRetainedTreeArtifact_v3(aliases{alias},originals{k}.sha256,o.ManifestSource,o.RestoreRoot,c);
  assert(strcmp(resolved,back.source.path)&&binding.original_container_bytes_verified&&~binding.restored_now);
 end
end
refused=false;try,ResolveRetainedTreeArtifact_v3(originals{1}.path,repmat('0',1,64),o.ManifestSource,o.RestoreRoot,c);catch err,refused=strcmp(err.identifier,'TreeArtifact:ExpectedSHA');end;assert(refused);
refused=false;try,ResolveRetainedTreeArtifact_v3('not-a-declared-exact-alias',originals{1}.sha256,o.ManifestSource,o.RestoreRoot,c);catch err,refused=strcmp(err.identifier,'TreeArtifact:UnknownAlias');end;assert(refused);
audit=struct('schema','independent-original-container-tree-exact-byte-restoration-audit-v1','manifest_source',o.ManifestSource, ...
 'original_root',o.OriginalRoot,'restoration',restored,'file_comparisons',{comparisons}, ...
 'all_original_container_bytes_and_fresh_SHA256_equal',true,'original_file_count',numel(originals), ...
 'every_original_absolute_and_repository_relative_consumer_alias_verified',true,'wrong_SHA_and_unknown_alias_controls_passed',true, ...
 'restored_cache_retained_outside_repository',true,'original_files_retired',0,'scientific_payloads_loaded',0, ...
 'scientific_requalification_or_whole_runtime_recovery_claimed',false,'Windows_native_execution_claimed',false, ...
 'methods',{methods},'executed_caller',o.CallerSource,'run_context',c.snapshot());
save(o.OutputFile,'audit','-v7');assert(identity(o.OutputFile).bytes<=8*1024^2);
for pass=1:2,z=load(o.OutputFile,'audit');assert(isequaln(z.audit,audit)&&strcmp(C1ScientificDigest_v3(z.audit),C1ScientificDigest_v3(audit)));end
guards(reads,c);assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('RETAINED_TREE_ORIGINAL_BYTE_AUDIT_GREEN originalFiles%d allBytesEqual1 originalRetirements0 payloadLoads0 maps0\n',numel(originals));
end
function out=asCells(v),if iscell(v),out=reshape(v,1,[]);else,assert(isstruct(v));out=reshape(num2cell(v),1,[]);end,end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'bytes',d.bytes,'sha256',RoundSHA256_v3(p));end
function verify(ref),actual=identity(ref.path);assert(strcmp(actual.path,ref.path)&&actual.bytes==ref.bytes&&strcmp(actual.sha256,ref.sha256),'TreeArchiveAudit:Changed','A pinned original or archive source changed.');end
function guards(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function out=uniqueRefs(refs)
refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};
for k=reshape(order,1,[])
 v=refs{k};v=struct('path',v.path,'bytes',v.bytes,'sha256',v.sha256);
 if ~isempty(out)&&strcmp(v.path,out{end}.path),assert(isequal(v,out{end}));else,out{end+1}=v;end
end
end
