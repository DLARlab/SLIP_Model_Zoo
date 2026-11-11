function result=ExactXZBytesRegression_v3(o)
% Actual Java stream round trip, capacity/refusal checks and optional external XZ.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);c=o.RunContext;c.check();
assert(~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile)));
if isfield(o,'SourceFiles')
    assert(iscell(o.SourceFiles));for k=1:numel(o.SourceFiles),assert(isequal(identity(o.SourceFiles{k}.path),o.SourceFiles{k}));end
end
folder=char(java.io.File(tempname).getCanonicalPath());assert(~isfolder(folder));mkdir(folder);
bytes=repmat(uint8(0:255).',10000,1);input=fullfile(folder,'original.bin');writeBytes(input,bytes);source=identity(input);
encoded=ExactXZBytes_v3(struct('Action','encode','RunContext',c,'Source',source, ...
    'OutputFile',fullfile(folder,'encoded.xz'),'MaximumOutputBytes',4*1024^2,'DictionaryMiB',1));
request=struct('Action','decode','RunContext',c,'Source',encoded.output,'OutputFile',fullfile(folder,'restored.bin'), ...
    'MaximumOutputBytes',double(numel(bytes)),'MemoryLimitMiB',4,'ExpectedBytes',double(numel(bytes)),'ExpectedSHA256',source.sha256);
decoded=ExactXZBytes_v3(request);actual=readBytes(decoded.output.path);
assert(isa(actual,'uint8')&&isequal(size(actual),size(bytes))&&isequaln(actual,bytes)&& ...
    strcmp(decoded.output.sha256,source.sha256)&&decoded.output.bytes==numel(bytes));
checks={};bad=request;bad.OutputFile=fullfile(folder,'wrong-sha.bin');bad.ExpectedSHA256=repmat('0',1,64);
checks{end+1}=refuse(@()ExactXZBytes_v3(bad),'ExactXZ:RestoredIdentity','wrong-original-SHA');
bad=request;bad.OutputFile=fullfile(folder,'wrong-compressed.bin');bad.Source.sha256=repmat('0',1,64);
checks{end+1}=refuse(@()ExactXZBytes_v3(bad),'ExactXZ:Changed','wrong-compressed-SHA');
bad=request;bad.OutputFile=input;
checks{end+1}=refuse(@()ExactXZBytes_v3(bad),'ExactXZ:Output','no-overwrite');
bad=request;bad.OutputFile=fullfile(folder,'capacity.bin');bad.MaximumOutputBytes=double(numel(bytes)-1);bad.ExpectedBytes=bad.MaximumOutputBytes;
checks{end+1}=refuse(@()ExactXZBytes_v3(bad),'ExactXZ:OutputCapacity','decoded-capacity-before-overflow');
assert(dir(bad.OutputFile).bytes<=bad.MaximumOutputBytes);
bad=request;bad.OutputFile=fullfile(folder,'memory.bin');bad.MemoryLimitMiB=1;
checks{end+1}=refuseJavaClass(@()ExactXZBytes_v3(bad),'org.tukaani.xz.MemoryLimitException','decoder-memory-capacity');
truncated=readBytes(encoded.output.path);truncated=truncated(1:floor(numel(truncated)/2));
truncatedFile=fullfile(folder,'truncated.xz');writeBytes(truncatedFile,truncated);
bad=request;bad.OutputFile=fullfile(folder,'truncated.bin');bad.Source=identity(truncatedFile);
checks{end+1}=refuseJavaClass(@()ExactXZBytes_v3(bad),'java.io.EOFException','truncated-external-stream');
assert(isequal(identity(input),source)&&isequal(readBytes(input),bytes));
probe=struct('performed',false,'MAT_or_JSON_payload_decoded',false);
if isfield(o,'ExternalProbe')
    p=o.ExternalProbe;assert(isequal(sort(fieldnames(p)),sort({'source';'expected_bytes';'expected_sha256';'memory_limit_MiB'})));
    request=struct('Action','decode','RunContext',c,'Source',p.source,'OutputFile',fullfile(folder,'external-restored.mat'), ...
        'MaximumOutputBytes',p.expected_bytes,'MemoryLimitMiB',p.memory_limit_MiB, ...
        'ExpectedBytes',p.expected_bytes,'ExpectedSHA256',p.expected_sha256);
    receipt=ExactXZBytes_v3(request);
    assert(receipt.output.bytes==p.expected_bytes&&strcmp(receipt.output.sha256,p.expected_sha256));
    probe=struct('performed',true,'byte_decode_receipt',receipt,'MAT_or_JSON_payload_decoded',false, ...
        'source_scientific_loaded_value_equivalence_not_retested',true);
end
meta=ExactXZBytes_v3(struct('Action','methods'));
result=struct('schema','exact-XZ-native-byte-stream-conformance-v1','passed',true, ...
    'binary_fixture_bytes',numel(bytes),'binary_roundtrip_uint8_shape_and_complete_bytes_equal',true, ...
    'encoder_receipt',encoded,'decoder_receipt',decoded,'negative_controls',{checks},'negative_control_count',numel(checks), ...
    'external_probe',probe,'new_maps',0,'MAT_or_JSON_source_payloads_decoded',0,'source_retirements',0, ...
    'actual_platform',computer,'actual_Java_version',version('-java'),'Windows_execution_claimed',false, ...
    'methods',{[{identity([mfilename('fullpath') '.m'])},meta.sources]},'run_context',c.snapshot());
save(o.OutputFile,'result','-v7');for k=1:2,z=load(o.OutputFile,'result');assert(isequaln(z.result,result)&&strcmp(C1ScientificDigest_v3(z.result),C1ScientificDigest_v3(result)));end
if isfield(o,'SourceFiles')
    for k=1:numel(o.SourceFiles),c.check();assert(isequal(identity(o.SourceFiles{k}.path),o.SourceFiles{k}));end
end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
% Only owned temporary test files are removed after all byte evidence is saved.
files=dir(folder);for k=1:numel(files),if ~files(k).isdir,delete(fullfile(folder,files(k).name));end,end;rmdir(folder);
fprintf('EXACT_XZ_BYTE_CONFORMANCE_GREEN binary2560000 refusals6 external%d maps0 payloadDecode0\n',probe.performed);
end
function control=refuse(call,expected,name)
actual='';try,call();catch err,actual=err.identifier;end
assert(strcmp(actual,expected),'ExactXZTest:Refusal','%s expected %s actual %s',name,expected,actual);
control=struct('name',name,'expected_identifier',expected,'actual_identifier',actual,'passed',true);
end
function control=refuseJavaClass(call,expectedClass,name)
actual='';message='';actualClass='';
try,call();catch err
    actual=err.identifier;message=err.message;
    if isa(err,'matlab.exception.JavaException'),actualClass=char(err.ExceptionObject.getClass().getName());end
end
assert(strcmp(actualClass,expectedClass),'ExactXZTest:Refusal','%s expected Java %s actual %s: %s',name,expectedClass,actualClass,message);
control=struct('name',name,'actual_identifier',actual,'expected_Java_class',expectedClass, ...
    'actual_Java_class',actualClass,'literal_message',message,'passed',true);
end
function writeBytes(file,bytes),fid=fopen(file,'wb');assert(fid>0);guard=onCleanup(@()fclose(fid));assert(fwrite(fid,bytes,'uint8')==numel(bytes));end
function bytes=readBytes(file),fid=fopen(file,'rb');assert(fid>0);guard=onCleanup(@()fclose(fid));bytes=fread(fid,Inf,'*uint8');end
function ref=identity(file),d=dir(file);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
