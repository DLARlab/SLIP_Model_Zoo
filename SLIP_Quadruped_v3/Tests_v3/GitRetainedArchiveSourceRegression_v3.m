function result=GitRetainedArchiveSourceRegression_v3(o)
% Exercise the public cold Git path, complete native bytes and refusals.
c=o.RunContext;c.check();verify(o.ManifestSource);verify(o.StorageSource);
assert(~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile))&&isfolder(o.ScratchParent));
scratch=canonical(tempname(o.ScratchParent));assert(mkdir(scratch));
source=fullfile(scratch,'source');assert(mkdir(source));
assert(copyfile(o.ManifestSource.path,fullfile(source,'manifest.json'))&& ...
    copyfile(o.StorageSource.path,fullfile(source,'git-parts.json')));
manifest=identity(fullfile(source,'manifest.json'));storage=identity(fullfile(source,'git-parts.json'));
m=jsondecode(fileread(manifest.path));s=jsondecode(fileread(storage.path));files=asCells(m.files);
alias=[m.original_relative_root '/' files{1}.relative_path];cache=fullfile(scratch,'cold');
[file,cold]=ResolveRetainedTreeArtifact_v3(alias,files{1}.sha256,manifest,cache,c);
assert(cold.restored_now&&cold.original_container_bytes_verified&& ...
    cold.archive_source_preparation.all_original_bytes_and_SHA256_verified&& ...
    cold.archive_source_preparation.git_writes==0&&cold.archive_source_preparation.fetches==0&& ...
    cold.restoration.all_original_file_bytes_and_tree_membership_equal&&cold.restoration.file_count==numel(files));
comparisons=cell(size(files));
for k=1:numel(files)
    c.check();f=files{k};actual=identity(fullfile(cache,strrep(f.relative_path,'/',filesep)));
    assert(actual.bytes==f.bytes&&strcmp(actual.sha256,f.sha256));
    comparisons{k}=struct('relative_path',f.relative_path,'bytes',actual.bytes,'sha256',actual.sha256,'equal',true);
end
[same,warm]=ResolveRetainedTreeArtifact_v3(alias,files{1}.sha256,manifest,cache,c);
assert(strcmp(same,file)&&~warm.restored_now&&warm.original_container_bytes_verified);
negative={};bad=s;bad.parts(1).git_blob_oid=bad.manifest.git_blob_oid;
negative{end+1}=probe(bad,'wrong-blob','GitArchive:BlobBinding');
bad=s;bad.pinned_commit=repmat('f',1,numel(s.pinned_commit));
negative{end+1}=probe(bad,'missing-object','GitArchive:MissingObjects');
bad=s;bad.parts(1).sha256=repmat('0',1,64);
negative{end+1}=probe(bad,'wrong-part-SHA','GitArchive:PartIdentity');
bad=s;bad.parts(1).repo_path='../escape';
negative{end+1}=probe(bad,'unsafe-path','GitArchive:Path');
existing=fullfile(scratch,'existing');assert(mkdir(existing));marker=fullfile(existing,'marker');writeBytes(marker,uint8('preserve'));before=identity(marker);
negative{end+1}=refuse(@()PrepareRetainedArchiveSource_v3(manifest,storage,existing,c),'GitArchive:Output','no-overwrite');verify(before);
negative{end+1}=refuse(@()ResolveRetainedTreeArtifact_v3(alias,repmat('0',1,64),manifest,cache,c), ...
    'TreeArtifact:ExpectedSHA','warm-wrong-SHA');
negative{end+1}=refuse(@()ResolveRetainedTreeArtifact_v3('not-an-alias',files{1}.sha256,manifest,cache,c), ...
    'TreeArtifact:UnknownAlias','warm-unknown-alias');
corrupt=fullfile(scratch,'corrupt');assert(mkdir(corrupt));
assert(copyfile(manifest.path,fullfile(corrupt,'manifest.json'))&&copyfile(storage.path,fullfile(corrupt,'git-parts.json')));
writeBytes(fullfile(corrupt,s.parts(1).file),uint8(0));corruptPart=identity(fullfile(corrupt,s.parts(1).file));
negative{end+1}=refuse(@()ResolveRetainedTreeArtifact_v3(alias,files{1}.sha256,identity(fullfile(corrupt,'manifest.json')),fullfile(scratch,'must-not-exist'),c), ...
    'TreeArtifact:Changed','present-corrupt-part');verify(corruptPart);
verify(o.ManifestSource);verify(o.StorageSource);c.check();
result=struct('schema','git-retained-archive-native-cold-source-conformance-v1','passed',true, ...
    'manifest_source',o.ManifestSource,'storage_source',o.StorageSource,'cold_public_read',cold,'warm_public_read',warm, ...
    'all_member_fresh_comparisons',{comparisons},'file_count',numel(files),'all_member_bytes_and_SHA256_equal',true, ...
    'negative_controls',{negative},'negative_control_count',numel(negative),'git_writes',0,'fetches',0, ...
    'source_retirements',0,'Windows_native_execution_claimed',false,'owned_external_fixture_removed',true, ...
    'regression_source',identity([mfilename('fullpath') '.m']),'run_context',c.snapshot());
save(o.OutputFile,'result','-v7');for k=1:2,z=load(o.OutputFile,'result');assert(isequaln(z.result,result));end
rmdir(scratch,'s');
fprintf('GIT_RETAINED_ARCHIVE_CONFORMANCE_GREEN members%d negatives%d gitWrites0 fetches0 retirements0\n',numel(files),numel(negative));

    function control=probe(value,label,expected)
        descriptor=fullfile(scratch,[label '.json']);fid=fopen(descriptor,'w');assert(fid>0);guard=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',jsonencode(value));clear guard;
        control=refuse(@()PrepareRetainedArchiveSource_v3(manifest,identity(descriptor),fullfile(scratch,[label '-output']),c),expected,label);
    end
end
function control=refuse(call,expected,label)
actual='';try,call();catch err,actual=err.identifier;end
assert(strcmp(actual,expected),'GitArchiveTest:Control','%s expected%s actual%s',label,expected,actual);
control=struct('label',label,'expected',expected,'actual',actual,'passed',true);
end
function writeBytes(file,bytes),assert(~isfile(file));f=fopen(file,'wb');assert(f>0);guard=onCleanup(@()fclose(f));assert(fwrite(f,bytes,'uint8')==numel(bytes));end
function v=asCells(v),if isstruct(v),v=num2cell(v);end;v=reshape(v,1,[]);end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'bytes',d.bytes,'sha256',RoundSHA256_v3(p));end
function verify(ref),assert(isequal(identity(ref.path),ref));end
