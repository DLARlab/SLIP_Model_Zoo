function state=RegisterCurrentPKControls_v3(state,root)
%REGISTERCURRENTPKCONTROLS_V3 Append immutable current-core acquisition sources.
% Native metadata selection only. The production reader and periodic service
% must freshly reconstruct/replay/correct every queued control. Typed E/M
% relations are not promoted to physical continuation edges.
if nargin<2,root=fileparts(mfilename('fullpath'));end
root=canonical(root);addpath(root);V3AddPaths_v3(root);
assert(isstruct(state)&&isscalar(state)&&isfield(state,'configuration')&& ...
    isfield(state.configuration,'sources')&&isfield(state,'queue')&&iscell(state.queue), ...
    'RegisterCurrentPK:State','Require an existing native campaign state.');
originalSources=state.configuration.sources;
version='current-PK-working-core-controls-v1-20261106';
folder=fullfile(root,'Research_v3','C1','Compact_Exports_20261030', ...
    'PK15h_20261104_FinalCurrentWorkingCoreSet01');
expected={'f76a21ac424bab9d60bdda484c5ac217dcc4769ba7c3659acf33df5f785728db', ...
    '2d26534db60084774e4e1f72086d3a895cef0a53aeb015f6ef3e383e99f00a1f'};
counts=[621 524];cores=cell(1,2);registrations=cell(1,2);
for component=1:2
    file=canonical(fullfile(folder,sprintf('C1_PK_Component_%04d_WorkingCore29.mat',component)));
    before=RoundSHA256_v3(file);
    assert(strcmp(before,expected{component}),'RegisterCurrentPK:SourceSHA','Current core bytes changed: %s.',file);
    names=whos('-file',file);
    assert(isequal(sort({names.name}),{'core_digest','solution_core29','working_storage','working_storage_digest'}), ...
        'RegisterCurrentPK:Variables','Require the exact four-variable working core format.');
    data=load(file,'solution_core29','core_digest');c=data.solution_core29;
    assert(isstruct(c)&&isscalar(c)&&strcmp(c.schema,'C1-self-contained-solution-core29-v1')&& ...
        strcmp(c.layout,'rows1:14=initial_state;15:28=full_stride;29=period; columns=stored occurrences')&& ...
        strcmp(C1ScientificDigest_v3(c),data.core_digest),'RegisterCurrentPK:CoreDigest','Require the bound complete typed core.');
    assert(c.point_count==counts(component)&&isa(c.solution_matrix,'double')&&isreal(c.solution_matrix)&& ...
        isequal(size(c.solution_matrix),[29,counts(component)])&&all(isfinite(c.solution_matrix),'all')&& ...
        all(c.solution_matrix(29,:)>0),'RegisterCurrentPK:Matrix','Current native matrix/count changed.');
    assert(isa(c.native_energy,'double')&&isreal(c.native_energy)&& ...
        isequal(size(c.native_energy),[1,counts(component)])&&all(isfinite(c.native_energy)), ...
        'RegisterCurrentPK:Energy','Require literal finite native energy inventory.');
    assert(iscell(c.parameters)&&isequal(size(c.parameters),[counts(component),1])&& ...
        all(cellfun(@(p)isequal(p(:),state.configuration.principal_parameter),c.parameters)), ...
        'RegisterCurrentPK:Parameter','Current controls must use the literal principal parameter vector.');
    assert(strcmp(c.graph.schema,'C1-essential-branch-graph-v1')&& ...
        all(isfield(c.graph,{'physical_edges','record_equalities','qualified_aliases','numerical_seams'})), ...
        'RegisterCurrentPK:TypedGraph','Typed current graph identity is required.');
    assert(strcmp(before,RoundSHA256_v3(file)),'RegisterCurrentPK:SourceChanged','Source changed during native inventory.');
    vx=c.solution_matrix(2,:);[lo,imin]=min(vx);[hi,imax]=max(vx);
    registrations{component}=struct('schema','immutable-current-PK-source-registration-v1', ...
        'version',version,'path',file,'sha256',before,'current_component',component, ...
        'source_role','current','point_count',c.point_count,'matrix_size',size(c.solution_matrix), ...
        'velocity_observable','Stored native initial-section vx, row2 of core29; not mean speed or a phase-matched legacy flight apex.', ...
        'velocity_range',[lo hi],'velocity_extremum_columns',[imin imax], ...
        'native_energy_range',[min(c.native_energy),max(c.native_energy)], ...
        'typed_relation_counts',struct('physical_P',numel(c.graph.physical_edges), ...
            'exact_E',numel(c.graph.record_equalities),'qualified_aliases',numel(c.graph.qualified_aliases), ...
            'numerical_M',numel(c.graph.numerical_seams)), ...
        'reason','Current C1 README identifies these two working cores; prior P1 source groups alone omit the current long/short numerical components.', ...
        'relation_scope','Known numerical component membership retains P/E/M distinctions. Only physical_P relations are physical continuation edges; no global physical connection through E/M is inferred.', ...
        'reader_required','LoadC1WorkingSolutionCore29_v3 with expected_sha256, then fresh shared PSS admission and fine replays.', ...
        'recorded_policy_scope','Unchanged source bytes bind the complete recorded return policy; registration does not replace its settings.', ...
        'fresh_admission_claimed',false);
    cores{component}=c;
end
if isfield(state,'current_pk_registration')&&isequal(state.current_pk_registration,true)
    assert(isfield(state,'source_registrations')&&iscell(state.source_registrations), ...
        'RegisterCurrentPK:Registration','The completed flag requires immutable source registrations.');
    for component=1:2
        current=registrations{component};matches=find(cellfun(@(r)isstruct(r)&&isfield(r,'path')&& ...
            strcmp(canonical(r.path),current.path),state.source_registrations));
        assert(numel(matches)==1,'RegisterCurrentPK:Registration','Each current source must have exactly one registration.');
        saved=state.source_registrations{matches};
        assert(isfield(saved,'registration_digest')&& ...
            strcmp(C1ScientificDigest_v3(rmfield(saved,'registration_digest')),saved.registration_digest), ...
            'RegisterCurrentPK:RegistrationDigest','The complete immutable registration, including selected jobs, changed.');
        for key=fieldnames(current).'
            assert(isfield(saved,key{1})&&isequaln(saved.(key{1}),current.(key{1})), ...
                'RegisterCurrentPK:RegistrationChanged','Immutable registration differs in %s.',key{1});
        end
    end
    assert(isequaln(originalSources,state.configuration.sources));return
end
assert(isfield(state,'records')&&iscell(state.records),'RegisterCurrentPK:Reference','Retained control records are required.');
reference=[];
for k=numel(state.records):-1:1
    r=state.records{k};
    if isfield(r,'id')&&(strcmp(r.id,'B_reflected')||startsWith(r.id,'B_reflected_recovery'))&& ...
            isfield(r,'accepted')&&r.accepted&&isfield(r,'metrics')&&isfield(r.metrics,'energy')
        reference=r;break
    end
end
assert(~isempty(reference),'RegisterCurrentPK:Reference','A freshly admitted reflected B control with recorded energy is required.');
target=reference.metrics.energy;validateattributes(target,{'numeric'},{'scalar','real','finite'});
long=cores{1};short=cores{2};distance=abs(long.native_energy-target);best=min(distance);ties=find(distance==best);
positive=ties(long.solution_matrix(2,ties)>0);if ~isempty(positive),matched=positive(1);else,matched=ties(1);end
[~,high]=max(long.solution_matrix(2,:));[vmax,held]=max(short.solution_matrix(2,:));
candidates=find(short.solution_matrix(2,:)>0&(1:short.point_count)~=held);
assert(~isempty(candidates),'RegisterCurrentPK:Interior','No positive interior short-component candidate.');
[~,which]=min(abs(short.solution_matrix(2,candidates)-.99*vmax));inward=candidates(which);
physical=short.graph.physical_edges;
incoming=any(cellfun(@(edge)edge.to==inward,physical));outgoing=any(cellfun(@(edge)edge.from==inward,physical));
assert(inward~=held&&incoming&&outgoing,'RegisterCurrentPK:Interior','The selected short control must have physical predecessor/successor and exclude the held maximum.');
ids={'PK_current_long_energy_matched','PK_current_long_high','PK_current_short_inward'};
indices=[matched high inward];components=[1 1 2];jobs=cell(1,3);
for k=1:3
    component=components(k);registration=registrations{component};
    jobs{k}=struct('kind','core-control','id',ids{k},'source',registration.path, ...
        'index',indices(k),'expected_sha256',registration.sha256,'reflect',false, ...
        'symmetry','pronk','current_component',component,'enqueue_sector',true, ...
        'source_role','current','source_registration_version',version);
end
jobs{1}.energy=target;jobs{1}.matching_reference_action=reference.id;
jobs{1}.selection_rule='Nearest stored native energy to the freshly admitted reflected B control; exact ties prefer positive vx. Fixed target energy belongs inside correction.';
if isfield(reference,'file')&&isfile(reference.file)
    jobs{1}.matching_reference_file=canonical(reference.file);
    jobs{1}.matching_reference_sha256=RoundSHA256_v3(reference.file);
end
jobs{2}.selection_rule='Maximum positive initial-section horizontal velocity in the current long numerical component.';
jobs{3}.selection_rule='Closest positive initial-section vx to .99 of the current short maximum; maximum column excluded; physical predecessor/successor required.';
jobs{3}.held_maximum_column_excluded=held;jobs{3}.target_section_velocity=.99*vmax;
for component=1:2
    selected=find(components==component);registration=registrations{component};
    registration.selected_jobs=jobs(selected);registration.registered_utc=char(datetime('now','TimeZone','UTC','Format',"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"));
    registration.registration_digest=C1ScientificDigest_v3(registration);
    if ~isfield(state,'source_registrations'),state.source_registrations={};end
    assert(iscell(state.source_registrations),'RegisterCurrentPK:Registration','Use a cell journal of immutable registrations.');
    assert(~any(cellfun(@(r)isstruct(r)&&isfield(r,'path')&&strcmp(canonical(r.path),registration.path),state.source_registrations)), ...
        'RegisterCurrentPK:Duplicate','An unflagged prior registration requires explicit reconciliation.');
    state.source_registrations{end+1}=registration;
end
state.queue=[jobs,state.queue(:).'];state.current_pk_registration=true;
assert(isequaln(originalSources,state.configuration.sources),'RegisterCurrentPK:Mutation','Initial immutable configuration.sources must remain unchanged.');
end
function path=canonical(path),path=char(java.io.File(char(path)).getCanonicalPath());end
