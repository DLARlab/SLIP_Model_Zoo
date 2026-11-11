function audit=ObserveScientificPointSources_v3(o)
%OBSERVESCIENTIFICPOINTSOURCES_V3 Observe known whole point-file layouts.
% This metadata observer never qualifies points, infers their producer or
% replaces the collector's later complete native census and source audit.
r=V3Root_v3(mfilename('fullpath'));V3AddPaths_v3(r);c=o.RunContext;c.check();
verify(o.DeclarationsSource);declared=jsondecode(fileread(o.DeclarationsSource.path));
assert(strcmp(declared.schema,'known-periodic-point-source-observation-requests-v1')&& ...
    isstruct(declared.rows)&&~isempty(declared.rows));
assert(isnumeric(o.MaximumDecodedBytesPerSource)&&isscalar(o.MaximumDecodedBytesPerSource)&& ...
    isfinite(o.MaximumDecodedBytesPerSource)&&o.MaximumDecodedBytesPerSource>0&& ...
    o.MaximumDecodedBytesPerSource==fix(o.MaximumDecodedBytesPerSource));
assert(o.MaximumAuditBytes==8*1024^2&&~isfile(o.OutputFile)&&~isfile(o.ProgressFile)&& ...
    ~strcmp(canonical(o.OutputFile),canonical(o.ProgressFile))&& ...
    isfolder(fileparts(o.OutputFile))&&isfolder(fileparts(o.ProgressFile))&& ...
    startsWith(canonical(o.OutputFile),[r filesep])&&startsWith(canonical(o.ProgressFile),[r filesep]));
names={mfilename,'V3Root_v3','V3AddPaths_v3','C1ScientificDigest_v3','RoundSHA256_v3', ...
    'HybridOrbit_v3','Trajectory_v3','PoincareSection_v3','QuadrupedSchema_v3'};
methods=cellfun(@(n)identity(which(n)),names,'UniformOutput',false);
sources=arrayfun(@(v)v.source,declared.rows,'UniformOutput',false);sources=reshape(sources,1,[]);
inputs=uniqueRefs([{o.DeclarationsSource},sources,methods]);
assert(equal(uniqueRefs(o.SourceFiles),inputs),'ScientificObservation:Registration','Register every source-byte, metadata and class/method read.');
for k=1:numel(inputs),c.check();verify(inputs{k});end
observations=cell(numel(declared.rows),1);
for k=1:numel(declared.rows)
    c.check();request=declared.rows(k);source=request.source;verify(source);
    assert(ischar(request.key)&&~isempty(request.key)&&ischar(request.purpose)&&~isempty(strtrim(request.purpose)));
    assert(ismember(request.scientific_role,{'periodic-point-envelope','periodic-point-envelope-with-storage'}));
    variables={'fine','orbit','record','report'};
    if strcmp(request.scientific_role,'periodic-point-envelope-with-storage'),variables{end+1}='storage';end
    assert(isequal(sort(reshape(cellstr(request.variables),1,[])),sort(variables)));
    header=whos('-file',source.path);schema=arrayfun(@(h)struct('name',h.name,'class',h.class,'shape',h.size), ...
        header,'UniformOutput',false);schema=reshape(schema,[],1);
    observation=struct('source',source,'scientific_role',request.scientific_role,'declared_key',request.key, ...
        'declared_retention_purpose',request.purpose,'whole_variable_schema',{schema}, ...
        'literal_whole_variable_header',header,'decoded_bytes_reported_by_whos',sum([header.bytes]), ...
        'actual_load_message_available',false,'original_producer_verified',false, ...
        'original_method_execution_or_ancestry_inferred',false,'complete_native_class_census_claimed',false, ...
        'scientific_coverage_or_qualification_claimed',false,'all_raw_HOLD',true);
    observations{k}=observation;saveProgress();
    assert(isequal(sort({header.name}),sort(variables)),'ScientificObservation:Variables','Unknown or extra whole variables remain HOLD.');
    validateHeader(header);
    assert(sum([header.bytes])<=o.MaximumDecodedBytesPerSource,'ScientificObservation:ReadBudget', ...
        'Keep the whole source HOLD when its complete decoded read exceeds the declared finite resource allocation.');
    [raw,messages,loadPolicy]=loadObservedMAT(source.path);
    observations{k}.literal_load_message_text=messages;observations{k}.actual_load_message_available=true;
    observations{k}.literal_actual_load_warning_policy=loadPolicy;
    observations{k}.actual_loaded_variable_names=fieldnames(raw);saveProgress();
    assert(isempty(messages),'ScientificObservation:LoadMessage','Retain literal load messages and the whole source under HOLD.');
    assert(isequal(sort(fieldnames(raw)),sort(reshape(variables,[],1))));
    for j=1:numel(header)
        value=raw.(header(j).name);assert(strcmp(class(value),header(j).class)&&isequal(size(value),header(j).size));
    end
    clear raw value;verify(source);
    observations{k}.known_top_variable_classes_shapes_and_actual_load_checked=true;
    saveProgress();fprintf('SCIENTIFIC_POINT_OBSERVATION %d/%d %s producerUnverified1 census0 maps0ODE0\n',k,numel(observations),request.key);
end
assert(numel(unique({declared.rows.key}))==numel(declared.rows)&& ...
    numel(unique(cellfun(@(v)v.source.path,observations,'UniformOutput',false)))==numel(observations));
texts=cellfun(@(v)struct('source',v,'literal_UTF8_MATLAB_source',readCode(v)),methods,'UniformOutput',false);
audit=struct('schema','observed-known-periodic-point-source-layouts-v1','declarations_source',o.DeclarationsSource, ...
    'observations',{observations},'methods',{methods},'literal_method_sources',{texts}, ...
    'maximum_decoded_bytes_per_source',o.MaximumDecodedBytesPerSource, ...
    'matlab_version',version,'matlab_release',version('-release'),'computer',computer, ...
    'scope','Only current immutable bytes, exact complete top-variable layouts and actual MATLAB load messages were observed. No original file producer, executed historical method, ancestry, whole native census, scientific coverage, admission or retirement is inferred.', ...
    'whole_native_class_census_claimed',false,'scientific_coverage_or_new_qualification_claimed',false, ...
    'original_source_producer_verified',false,'retirement_authorized',false,'all_raw_HOLD',true, ...
    'explicit_forward_simulation_or_solver_calls',0,'object_load_hooks_instrumented',false, ...
    'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
save(o.OutputFile,'audit','-v7');for k=1:2,z=load(o.OutputFile,'audit');assert(equal(z.audit,audit));end
q=dir(o.OutputFile);p=dir(o.ProgressFile);
assert(q.bytes+p.bytes+65536<=o.MaximumAuditBytes,'ScientificObservation:AuditCap','Keep complete metadata and raw HOLD on the original8MiB observer allocation.');
for k=1:numel(inputs),c.check();verify(inputs{k});end
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('SCIENTIFIC_POINT_OBSERVER_GREEN sources%d originalProducer0 wholeCensus0 coverage0 rawHOLD1 maps0ODE0\n',numel(observations));

    function saveProgress()
        progress=struct('schema','observed-point-source-layout-metadata-progress-v1', ...
            'declarations_source',o.DeclarationsSource,'observations',{observations(1:k)}, ...
            'scientific_completion_or_coverage_claimed',false,'all_raw_HOLD',true,'new_maps',0,'new_ODE',0,'run_context',c.snapshot());
        save(o.ProgressFile,'progress','-v7');
    end
end
function validateHeader(header)
for k=1:numel(header)
    h=header(k);
    switch h.name
        case 'orbit',known=(strcmp(h.class,'HybridOrbit_v3')&&isequal(h.size,[1 1]))||(strcmp(h.class,'double')&&prod(h.size)==0);
        case {'report','record','storage'},known=strcmp(h.class,'struct')&&isequal(h.size,[1 1]);
        case 'fine',known=strcmp(h.class,'cell');
        otherwise,known=false;
    end
    assert(known,'ScientificObservation:Schema','Unknown original top-variable classes or shapes remain HOLD.');
end
end
function text=readCode(v)
verify(v);assert(v.bytes<=1024^2);fid=fopen(v.path,'rb');assert(fid>0);closer=onCleanup(@()fclose(fid));bytes=fread(fid,Inf,'*uint8');clear closer;
assert(numel(bytes)==v.bytes&&~any(bytes==0));text=native2unicode(bytes.','UTF-8');assert(isequal(unicode2native(text,'UTF-8').',bytes));
end
function [raw,messages,policy]=loadObservedMAT(file)
settings=warning('query','all');[lastMessage,lastID]=lastwarn;
restore=onCleanup(@()restoreWarnings(settings,lastMessage,lastID));
warning('on','all');lastwarn('');messages=evalc('raw=load(file);');
policy=struct('all_warnings_enabled_only_during_actual_load',true, ...
    'literal_prior_warning_configuration',settings,'literal_prior_lastwarn_message',lastMessage, ...
    'literal_prior_lastwarn_identifier',lastID,'prior_configuration_and_lastwarn_restored_on_every_exit',true);
clear restore;
end
function restoreWarnings(settings,message,identifier),warning(settings);lastwarn(message,identifier);end
function refs=uniqueRefs(refs),[paths,ix]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));out={};for k=1:numel(ix),v=refs{ix(k)};if k>1&&strcmp(paths{k},paths{k-1}),assert(equal(v,out{end}));else,out{end+1}=v;end,end;refs=out;end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function v=identity(f),q=dir(f);assert(isscalar(q)&&~q.isdir);v=struct('path',canonical(f),'sha256',RoundSHA256_v3(f),'bytes',q.bytes);end
function verify(v),q=dir(v.path);assert(isscalar(q)&&~q.isdir&&strcmp(v.path,canonical(v.path))&&~java.nio.file.Files.isSymbolicLink(java.io.File(v.path).toPath())&&q.bytes==v.bytes&&strcmp(RoundSHA256_v3(v.path),v.sha256),'ScientificObservation:SourceChanged','An exact declared source or method changed.');end
