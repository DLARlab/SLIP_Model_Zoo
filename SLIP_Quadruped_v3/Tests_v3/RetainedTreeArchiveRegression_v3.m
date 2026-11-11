function result=RetainedTreeArchiveRegression_v3(o)
% Independent USTAR fixture, exact bytes, hostile entries and optional corpus.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);c=o.RunContext;c.check();
assert(~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile))&&isfolder(o.ScratchParent));
if isfield(o,'SourceFiles'),guards(o.SourceFiles,c);end
scratch=char(java.io.File(tempname(o.ScratchParent)).getCanonicalPath());mkdir(scratch);
data={unicode2native(char([65 10 945 21504]),'UTF-8').';repmat(uint8(0:255).',10000,1);zeros(0,1,'uint8')};
names={'plain.txt';'nested/binary.bin';'nested/empty.dat'};
tarFile=fullfile(scratch,'fixture.tar');makeTar(tarFile,names,data,'0');
[manifest,manifestRef,parts]=packet(tarFile,names,data,scratch,'normal',c);
meta=RetainedTreeArchive_v3(struct('Action','methods'));
joined=RetainedTreeArchive_v3(struct('Action','join','RunContext',c,'Parts',{parts}, ...
    'ExpectedBytes',manifest.archive.compressed_bytes,'ExpectedSHA256',manifest.archive.compressed_sha256, ...
    'OutputFile',fullfile(scratch,'public-joined.xz'),'SourceFiles',{uniqueRefs([parts,meta.sources])}));
assert(joined.original_byte_length_and_SHA256_equal&&strcmp(joined.file.sha256,manifest.archive.compressed_sha256));
restored=restore(manifestRef,parts,fullfile(scratch,'normal-tree'),c);
for k=1:3,assert(isequal(readBytes(restored.restored_files{k}.source.path),data{k}));end
assert(restored.file_count==3&&restored.original_named_bytes==sum(cellfun(@numel,data))&& ...
    restored.all_original_file_bytes_and_tree_membership_equal&&restored.scientific_MAT_or_JSON_payloads_loaded==0);
negative={};bad=manifestRef;bad.sha256=repmat('0',1,64);
negative{end+1}=refuse(@()restore(bad,parts,fullfile(scratch,'bad-manifest'),c),'TreeArchive:Changed','manifest-SHA');
bad=manifest;bad.files(1).sha256=repmat('0',1,64);ref=writeManifest(scratch,'wrong-member',bad);
negative{end+1}=refuse(@()restore(ref,parts,fullfile(scratch,'bad-member'),c),'TreeArchive:EntrySHA','member-SHA');
bad=manifest;bad.files=bad.files(2:end);ref=writeManifest(scratch,'missing-member',bad);
negative{end+1}=refuse(@()restore(ref,parts,fullfile(scratch,'missing-tree'),c),'TreeArchive:UnexpectedEntry','undeclared-member');
bad=manifest;bad.files(2).relative_path=upper(bad.files(1).relative_path);ref=writeManifest(scratch,'case-member',bad);
negative{end+1}=refuse(@()restore(ref,parts,fullfile(scratch,'case-tree'),c),'TreeArchive:NameCollision','case-collision');
bad=manifest;bad.files(1).relative_path='../escape';ref=writeManifest(scratch,'traversal-member',bad);
negative{end+1}=refuse(@()restore(ref,parts,fullfile(scratch,'traversal-tree'),c),'TreeArchive:MemberPath','manifest-traversal');
bad=manifest;bad.files(1).relative_path='AUX.txt';ref=writeManifest(scratch,'device-member',bad);
negative{end+1}=refuse(@()restore(ref,parts,fullfile(scratch,'device-tree'),c),'TreeArchive:PortableMember','reserved-device');
existing=fullfile(scratch,'existing');mkdir(existing);marker=fullfile(existing,'marker');writeBytes(marker,uint8('keep').');before=identity(marker);
negative{end+1}=refuse(@()restore(manifestRef,parts,existing,c),'TreeArchive:Output','no-overwrite');assert(isequal(identity(marker),before));
bad=manifest;bad.archive.parts=flipud(bad.archive.parts);ref=writeManifest(scratch,'reversed-parts',bad);
negative{end+1}=refuse(@()restore(ref,fliplr(parts),fullfile(scratch,'reversed-tree'),c),'TreeArchive:JoinedIdentity','ordered-parts');
linkTar=fullfile(scratch,'link.tar');makeTar(linkTar,names,data,'2');
[~,ref,linkParts]=packet(linkTar,names,data,scratch,'link',c);
negative{end+1}=refuse(@()restore(ref,linkParts,fullfile(scratch,'link-tree'),c),'TreeArchive:UnexpectedEntry','symbolic-link');
escapeTar=fullfile(scratch,'escape.tar');escapeNames=names;escapeNames{1}='../escaped-by-tar';makeTar(escapeTar,escapeNames,data,'0');
[escapeManifest,~,escapeParts]=packet(escapeTar,names,data,scratch,'escape',c);
ref=writeManifest(scratch,'escape-safe-manifest',escapeManifest);
negative{end+1}=refuse(@()restore(ref,escapeParts,fullfile(scratch,'escape-tree'),c),'TreeArchive:MemberPath','tar-traversal');
assert(~isfile(fullfile(scratch,'escaped-by-tar')));
external=struct('performed',false);
if isfield(o,'ExternalProbe')
    p=o.ExternalProbe;verify(p.manifest);m=jsondecode(fileread(p.manifest.path));sourceFiles=reshape(num2cell(m.files),1,[]);
    partRefs=partSources(p.manifest,m);probe=restore(p.manifest,partRefs,fullfile(scratch,'corpus-tree'),c);
    assert(probe.file_count==numel(sourceFiles));
    for k=1:numel(sourceFiles)
        c.check();f=sourceFiles{k};original=identity(fullfile(p.original_root,strrep(f.relative_path,'/',filesep)));
        assert(original.bytes==f.bytes&&strcmp(original.sha256,f.sha256)&& ...
            probe.restored_files{k}.source.bytes==f.bytes&&strcmp(probe.restored_files{k}.source.sha256,f.sha256));
    end
    external=struct('performed',true,'manifest',p.manifest,'original_root',p.original_root,'file_count',probe.file_count, ...
        'all_original_and_restored_file_SHA256_and_bytes_compared',true,'restoration',probe, ...
        'temporary_restored_copy_removed_after_saved_evidence',true,'scientific_payloads_loaded',0);
end
meta=RetainedTreeArchive_v3(struct('Action','methods'));
result=struct('schema','retained-tree-native-byte-restore-and-hostile-entry-conformance-v1','passed',true, ...
    'independent_USTAR_fixture_used',true,'binary_and_UTF8_and_empty_bytes_restored',true, ...
    'public_ordered_part_join_exercised',true, ...
    'negative_controls',{negative},'negative_control_count',numel(negative),'external_probe',external, ...
    'owned_temporary_fixtures_removed_after_saved_evidence',true,'source_retirements',0,'scientific_payloads_loaded',0, ...
    'methods',{[{identity([mfilename('fullpath') '.m'])},meta.sources]},'run_context',c.snapshot());
save(o.OutputFile,'result','-v7');for k=1:2,z=load(o.OutputFile,'result');assert(isequaln(z.result,result)&&strcmp(C1ScientificDigest_v3(z.result),C1ScientificDigest_v3(result)));end
if isfield(o,'SourceFiles'),guards(o.SourceFiles,c);end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);rmdir(scratch,'s');
fprintf('RETAINED_TREE_CONFORMANCE_GREEN exact3 hostile10 external%d payloadLoads0 sourceRetirements0\n',external.performed);
end
function answer=restore(manifest,parts,output,c)
meta=RetainedTreeArchive_v3(struct('Action','methods'));
answer=RetainedTreeArchive_v3(struct('Action','restore','RunContext',c,'ManifestSource',manifest,'OutputRoot',output, ...
    'SourceFiles',{uniqueRefs([{manifest},parts,meta.sources])}));
end
function [manifest,ref,parts]=packet(tarFile,names,data,folder,label,c)
encoded=ExactXZBytes_v3(struct('Action','encode','RunContext',c,'Source',identity(tarFile), ...
    'OutputFile',fullfile(folder,[label '.xz']),'MaximumOutputBytes',8*1024^2,'DictionaryMiB',1));
blob=readBytes(encoded.output.path);cut=floor(numel(blob)/2);parts=cell(1,2);
for k=1:2
    file=fullfile(folder,sprintf('%s-p%02d.bin',label,k));bytes=blob(1:cut);if k==2,bytes=blob(cut+1:end);end
    writeBytes(file,bytes);parts{k}=identity(file);partRows(k,1)=struct('file',fileName(file),'bytes',double(numel(bytes)),'sha256',parts{k}.sha256); %#ok<AGROW>
end
for k=1:numel(names),fileRows(k,1)=struct('relative_path',names{k},'bytes',double(numel(data{k})),'sha256',byteSHA(data{k}));end %#ok<AGROW>
tar=identity(tarFile);manifest=struct('schema','retained-file-tree-byte-archive-v1','id',label, ...
    'original_source_root','/synthetic/fixture','original_relative_root','Tests_v3/synthetic', ...
    'archive',struct('codec','xz','parts',partRows,'compressed_bytes',encoded.output.bytes,'compressed_sha256',encoded.output.sha256, ...
    'tar_bytes',tar.bytes,'tar_sha256',tar.sha256,'decoder_memory_MiB',4),'files',fileRows);
ref=writeManifest(folder,[label '-manifest'],manifest);
end
function ref=writeManifest(folder,label,value),file=fullfile(folder,[label '.json']);assert(~isfile(file));f=fopen(file,'w');assert(f>0);guard=onCleanup(@()fclose(f));fprintf(f,'%s\n',jsonencode(value));clear guard;ref=identity(file);end
function parts=partSources(ref,m),v=m.archive.parts;if isstruct(v),v=num2cell(v);end;parts=cell(1,numel(v));for k=1:numel(v),p=v{k};parts{k}=struct('path',fullfile(fileparts(ref.path),p.file),'bytes',p.bytes,'sha256',p.sha256);end,end
function makeTar(file,names,data,firstType)
f=fopen(file,'wb');assert(f>0);guard=onCleanup(@()fclose(f));
for k=1:numel(names)
    name=uint8(names{k});assert(numel(name)<=100);payload=data{k};type='0';if k==1,type=firstType;end
    if type=='2',payload=zeros(0,1,'uint8');end
    h=zeros(512,1,'uint8');h(1:numel(name))=name;h(101:108)=[uint8('0000644') uint8(0)];
    h(109:116)=[uint8('0000000') uint8(0)];h(117:124)=h(109:116);
    h(125:136)=[uint8(sprintf('%011o',numel(payload))) uint8(0)];h(137:148)=[uint8('00000000000') uint8(0)];
    h(149:156)=uint8(' ');h(157)=uint8(type);h(258:263)=[uint8('ustar') uint8(0)];h(264:265)=uint8('00');
    if type=='2',h(158:163)=uint8('target');end
    checksum=sum(double(h));h(149:156)=[uint8(sprintf('%06o',checksum)) uint8(0) uint8(' ')];
    assert(fwrite(f,h,'uint8')==512&&fwrite(f,payload,'uint8')==numel(payload));
    n=mod(-numel(payload),512);assert(fwrite(f,zeros(n,1,'uint8'),'uint8')==n);
end
assert(fwrite(f,zeros(1024,1,'uint8'),'uint8')==1024);
end
function control=refuse(call,expected,label),actual='';try,call();catch err,actual=err.identifier;end;assert(strcmp(actual,expected),'TreeArchiveTest:Control','%s expected %s actual %s',label,expected,actual);control=struct('label',label,'expected',expected,'actual',actual,'passed',true);end
function writeBytes(file,bytes),assert(~isfile(file));f=fopen(file,'wb');assert(f>0);guard=onCleanup(@()fclose(f));assert(fwrite(f,bytes,'uint8')==numel(bytes));end
function bytes=readBytes(file),f=fopen(file,'rb');assert(f>0);guard=onCleanup(@()fclose(f));bytes=fread(f,Inf,'*uint8');bytes=bytes(:);end
function sha=byteSHA(bytes),d=java.security.MessageDigest.getInstance('SHA-256');if ~isempty(bytes),d.update(bytes);end;v=typecast(d.digest(),'uint8');sha=lower(reshape(dec2hex(v,2).',1,[]));end
function n=fileName(p),[~,n,e]=fileparts(p);n=[n e];end
function ref=identity(file),d=dir(file);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function verify(ref),assert(isequal(identity(ref.path),ref));end
function guards(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function refs=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=reshape(order,1,[]),v=refs{k};if ~isempty(out)&&strcmp(v.path,out{end}.path),assert(isequaln(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
