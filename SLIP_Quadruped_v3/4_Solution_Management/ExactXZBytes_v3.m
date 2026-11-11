function result=ExactXZBytes_v3(o)
% Stream exact bytes through XZ; no MAT/JSON payload is decoded.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);
jar=fullfile(fileparts(mfilename('fullpath')),'ThirdParty','xz-1.12.jar');
jarRef=identity(jar);
assert(strcmp(jarRef.sha256,'3e158a87bd73d8afb4b6e8239c013b7d049c48563f45860ce99cd2e448cf4a6b'), ...
    'ExactXZ:Dependency','The registered unmodified XZ binary is required.');
names={'V3Root_v3','V3AddPaths_v3','RoundSHA256_v3','NumericalRunContext_v3'};
methods=[{identity([mfilename('fullpath') '.m'])},cellfun(@(n)identity(which(n)),names,'UniformOutput',false),{jarRef}];
assert(isstruct(o)&&isscalar(o)&&isfield(o,'Action'));
if strcmp(o.Action,'methods'),result=struct('sources',{methods},'payloads_decoded',0);return,end
encode=strcmp(o.Action,'encode');decode=strcmp(o.Action,'decode');
assert(encode||decode,'ExactXZ:Action','Use encode, decode or methods.');
common={'Action';'RunContext';'Source';'OutputFile';'MaximumOutputBytes'};
extra={'MemoryLimitMiB';'ExpectedBytes';'ExpectedSHA256'};
if encode,extra={'DictionaryMiB'};end
assert(isequal(sort(fieldnames(o)),sort([common;extra])),'ExactXZ:Options','Explicit mode-specific options are required.');
c=o.RunContext;c.check();verify(o.Source);
assert(ischar(o.OutputFile)&&isrow(o.OutputFile)&&~isempty(o.OutputFile));
output=canonical(o.OutputFile);parent=fileparts(output);
assert(strcmp(output,o.OutputFile)&&isfolder(parent)&&~isfile(output)&&~isfolder(output)&& ...
    ~java.nio.file.Files.isSymbolicLink(java.io.File(output).toPath()), ...
    'ExactXZ:Output','A new canonical output file in an existing directory is required.');
assert(isa(o.MaximumOutputBytes,'double')&&isscalar(o.MaximumOutputBytes)&&isfinite(o.MaximumOutputBytes)&& ...
    o.MaximumOutputBytes>=0&&o.MaximumOutputBytes==fix(o.MaximumOutputBytes));
if encode
    assert(isa(o.DictionaryMiB,'double')&&isscalar(o.DictionaryMiB)&&ismember(o.DictionaryMiB,[1 2 4 8 16 32 64]), ...
        'ExactXZ:Dictionary','Register an encoder dictionary from 1 through 64 MiB.');
else
    assert(isa(o.MemoryLimitMiB,'double')&&isscalar(o.MemoryLimitMiB)&&isfinite(o.MemoryLimitMiB)&& ...
        o.MemoryLimitMiB>=1&&o.MemoryLimitMiB<=512&&o.MemoryLimitMiB==fix(o.MemoryLimitMiB));
    assert(isa(o.ExpectedBytes,'double')&&isscalar(o.ExpectedBytes)&&isfinite(o.ExpectedBytes)&& ...
        o.ExpectedBytes>=0&&o.ExpectedBytes==fix(o.ExpectedBytes)&&o.ExpectedBytes<=o.MaximumOutputBytes&& ...
        ischar(o.ExpectedSHA256)&&~isempty(regexp(o.ExpectedSHA256,'^[0-9a-f]{64}$','once')), ...
        'ExactXZ:ExpectedIdentity','Decode requires the original byte length and SHA-256.');
end
% MATLAB's dynamic Java path is used without clearing classes or numerical state.
try,options=javaObject('org.tukaani.xz.LZMA2Options');
catch err
    if ~contains(err.message,'org.tukaani.xz.LZMA2Options'),rethrow(err),end
    javaaddpath(jar);options=javaObject('org.tukaani.xz.LZMA2Options');
end
loadedJar=canonical(char(java.io.File(options.getClass().getProtectionDomain().getCodeSource().getLocation().toURI()).getPath()));
assert(strcmp(loadedJar,jarRef.path)&&strcmp(RoundSHA256_v3(loadedJar),jarRef.sha256), ...
    'ExactXZ:ClassEpoch','A differently loaded XZ class epoch must refuse.');
runtime=java.lang.Runtime.getRuntime();
availableHeap=double(runtime.maxMemory())-double(runtime.totalMemory())+double(runtime.freeMemory());
if encode
    options.setDictSize(int32(o.DictionaryMiB*1024^2));
    estimatedWorkBytes=double(options.getEncoderMemoryUsage())*1024;
else
    estimatedWorkBytes=o.MemoryLimitMiB*1024^2;
end
assert(estimatedWorkBytes+16*1024^2<=availableHeap,'ExactXZ:JavaMemory', ...
    'The registered XZ memory limit or encoder estimate must fit available Java heap with 16 MiB reserved.');
sourceStream=java.io.FileInputStream(o.Source.path);sourceGuard=onCleanup(@()sourceStream.close());
reserved=java.io.File(output);assert(reserved.createNewFile(),'ExactXZ:Output','No existing output may be overwritten.');
targetStream=java.io.FileOutputStream(output);targetGuard=onCleanup(@()targetStream.close());
if encode
    wrapped=javaObject('org.tukaani.xz.XZOutputStream',targetStream,options);
    wrapperGuard=onCleanup(@()wrapped.close());
    reader=java.nio.channels.Channels.newChannel(sourceStream);
    writer=java.nio.channels.Channels.newChannel(wrapped);
else
    wrapped=javaObject('org.tukaani.xz.XZInputStream',sourceStream,int32(o.MemoryLimitMiB*1024));
    wrapperGuard=onCleanup(@()wrapped.close());
    reader=java.nio.channels.Channels.newChannel(wrapped);
    writer=targetStream.getChannel();
end
buffer=java.nio.ByteBuffer.allocate(1024^2);digest=java.security.MessageDigest.getInstance('SHA-256');copied=0;
while true
    c.check();buffer.clear();count=reader.read(buffer);
    if count<0,break,end
    if count==0,continue,end
    if decode
        assert(copied+double(count)<=o.MaximumOutputBytes,'ExactXZ:OutputCapacity','The candidate output and original input remain on a capacity refusal.');
    end
    buffer.flip();digest.update(buffer);buffer.flip();
    while buffer.hasRemaining(),c.check();writer.write(buffer);end
    copied=copied+double(count);
    assert(double(targetStream.getChannel().position())<=o.MaximumOutputBytes, ...
        'ExactXZ:OutputCapacity','The candidate output and original input remain on a capacity refusal.');
end
if encode,wrapped.finish();end
clear wrapperGuard targetGuard sourceGuard;
c.check();ref=identity(output);copiedSHA=hexDigest(digest);
assert(ref.bytes<=o.MaximumOutputBytes,'ExactXZ:OutputCapacity','A complete output exceeding the registered capacity is retained.');
if encode
    assert(copied==o.Source.bytes&&strcmp(copiedSHA,o.Source.sha256),'ExactXZ:CopiedIdentity','Every original byte must reach the encoder.');
else
    assert(copied==o.ExpectedBytes&&ref.bytes==o.ExpectedBytes&&strcmp(copiedSHA,o.ExpectedSHA256)&& ...
        strcmp(ref.sha256,o.ExpectedSHA256),'ExactXZ:RestoredIdentity','Every restored byte must match the registered original identity.');
end
verify(o.Source);for k=1:numel(methods),verify(methods{k});end
result=struct('schema','streamed-exact-XZ-byte-transform-v1','action',o.Action,'source',o.Source,'output',ref, ...
    'streamed_uncompressed_bytes',copied,'streamed_uncompressed_SHA256',copiedSHA, ...
    'payloads_decoded_as_MAT_or_JSON',0,'original_sources_retired',0,'scientific_coverage_inferred',false, ...
    'registered_decoder_limit_or_encoder_estimate_bytes',estimatedWorkBytes,'available_Java_heap_observed_before_transform',availableHeap, ...
    'external_xz_executable_required',false,'actual_loaded_dependency',jarRef,'methods',{methods},'run_context',c.snapshot());
end
function digest=hexDigest(engine),raw=typecast(engine.digest(),'uint8');digest=lower(reshape(dec2hex(raw,2).',1,[]));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(ref),assert(strcmp(ref.path,canonical(ref.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(ref.path).toPath())&& ...
    isequal(identity(ref.path),ref),'ExactXZ:Changed','An exact source or method changed.');end
