function publication=ExportQualifiedNativePointSet_v3(options)
%EXPORTQUALIFIEDNATIVEPOINTSET_V3 Compact native points without inferred edges.
% Sources is a cell of {source:{file,sha256}, facts:<plain provenance>}.
% Each source must contain orbit/report/record/fine. The full source payload
% is inspected and projected; only registered dense Trajectory arrays lose
% samples. This copies earned admission facts and never admits a point.
ctx=options.RunContext;assert(isa(ctx,'NumericalRunContext_v3'));ctx.check();
entries=options.Sources;assert(iscell(entries)&&~isempty(entries));folder=options.OutputFolder;assert(~isfolder(folder));mkdir(folder);mkdir(fullfile(folder,'point_custody'));
records=cell(size(entries));pointSources=cell(size(entries));factIDs=cell(size(entries));censuses=cell(size(entries));
for k=1:numel(entries)
 ctx.check();entry=entries{k};verify(entry.source);vars=whos('-file',entry.source.file);assert(all(ismember({'orbit','report','record','fine'},{vars.name})),'NativePointSet:Envelope','Explicit native point envelope required: %s',entry.source.file);
 raw=load(entry.source.file);orbit=raw.orbit;report=raw.report;
 assert(isa(orbit,'HybridOrbit_v3')&&isscalar(orbit)&&report.accepted,'NativePointSet:Admission');
 names={'full_closure','mode_closure','target_energy','trajectory_energy_variation','unscaled_family_equations','family_constraint','physical_inequalities','primitive_identity','replay_determinism'};
 assert(all(cellfun(@(n)isfield(report.acceptance_gates,n)&&isequal(report.acceptance_gates.(n),true),names)),'NativePointSet:NineGates');
 assert(iscell(raw.fine)&&numel(raw.fine)==2);steps=[.0005 .00025];
 for j=1:2,assert(isstruct(raw.fine{j})&&isscalar(raw.fine{j})&&isequal(raw.fine{j}.passed,true)&&raw.fine{j}.MaxStep==steps(j),'NativePointSet:Fine','Both original ordered plain fine observations must pass.');end
 [plain,census]=ProjectNativeScientificPayload_v3(raw,ctx);[sourceFacts,factDisposition]=ProjectPointQualificationFacts_v3(entry.facts);
 nativeID=OrbitContentIdentity_v3(orbit);label=char(report.classification.canonical_point_label);energy=report.family_conditions.actual_energy;
 assert(isequaln(orbit.period,report.primitive.primitive_period),'NativePointSet:Period','A nonprimitive stored cover needs an explicit speed convention.');
 meanVelocity=orbit.stride_displacement(1)/orbit.period;
 metadata=struct('component_identity',['nonedge-source-' entry.source.sha256],'order',1,'classification',label,'nativeE',energy,'signedmeanU',meanVelocity,'edge_enabled',false,'edge_from',[]);
 context=struct('role','accepted','occurrence_id',['source-sha256:' entry.source.sha256],'source_reference',entry.source,'source_index',1,'expected_index',k);
 record=EssentialBranchSolutionFile_v3.project(orbit,report,metadata,context);assert(strcmp(record.native_id,nativeID));
 facts=struct('schema','qualified-native-point-source-scientific-facts-v1','source',entry.source,'source_role_facts',sourceFacts,'source_role_dispositions',{factDisposition}, ...
  'native_id',nativeID,'all_nine_original_gates_passed',true,'two_original_fine_observations_passed',true,'payload',plain,'projection_census',census, ...
  'new_admission',false,'new_maps',0,'new_ODE',0,'ordinary_edges_claimed',false);
 file=fullfile(folder,'point_custody',sprintf('point_%04d.mat',k));save(file,'facts','-v7');two=load(file,'facts');assert(isequaln(two.facts,facts));
 records{k}=record;factIDs{k}=identity(file);censuses{k}=census;pointSources{k}=entry.source;verify(entry.source);
 fprintf('NATIVE_NONEDGE_CORE %d/%d %s id%s\n',k,numel(entries),label,nativeID);
end
nativeIDs=cellfun(@(v)v.native_id,records,'UniformOutput',false);assert(numel(unique(cellfun(@(e)[e.source.file '|' e.source.sha256],entries,'UniformOutput',false)))==numel(entries),'NativePointSet:DuplicateSource','Source occurrences must be deduplicated explicitly before export.');
branch=struct('schema','C1-essential-branch-graph-v1','role','qualified-native-nonedge-point-set','displayname',options.DisplayName, ...
 'physical_edges',{cell(0,1)},'record_equalities',{cell(0,1)},'qualified_aliases',{cell(0,1)},'numerical_seams',{cell(0,1)},'source_versions',{pointSources});
dataset=fullfile(folder,'Native_Qualified_Nonedge_Points_v3.mat');ix=EssentialBranchSolutionFile_v3.writeProjections(dataset,branch,records,96*1024^2);
assert(numel(ix.points)==numel(records)&&isempty(ix.edges));
[oa,ra,ma]=EssentialBranchSolutionFile_v3.loadSolutions(dataset,(1:numel(records)).');[ob,rb,mb]=EssentialBranchSolutionFile_v3.loadSolutions(dataset,(1:numel(records)).');
for k=1:numel(records)
 a=EssentialBranchSolutionFile_v3.project(oa{k},ra{k},ma{k},records{k}.context);b=EssentialBranchSolutionFile_v3.project(ob{k},rb{k},mb{k},records{k}.context);
 assert(~(oa{k}==ob{k})&&isequaln(a,records{k})&&isequaln(b,records{k}));
end
% Consolidate one plain compact capsule; per-point custody is temporary and
% remains available on a partial failure until a later cleanup ledger.
points=cell(size(records));for k=1:numel(points),verify(factIDs{k});z=load(factIDs{k}.file,'facts');points{k}=z.facts;end
capsule=struct('schema','qualified-native-nonedge-point-set-scientific-capsule-v1','points',{points},'native_ids',{nativeIDs},'source_ids',{pointSources}, ...
 'relations',options.Relations,'ordinary_edges',zeros(0,2),'new_admissions',0,'requires_fresh_replay',true,'scope',options.Scope);
file=fullfile(folder,'scientific_facts.mat');save(file,'capsule','-v7');first=load(file,'capsule');second=load(file,'capsule');assert(isequaln(first.capsule,capsule)&&isequaln(second.capsule,capsule));
publication=struct('schema','qualified-native-nonedge-point-set-publication-v1','dataset',identity(dataset),'scientific_capsule',identity(file),'point_count',numel(records), ...
 'ordinary_edge_count',0,'all_points_original_nine_fine2',true,'all_native_cores_and_IDs_two_load_checked',true,'all_source_payload_members_censused',true, ...
 'source_ids',{pointSources},'per_point_projection_censuses',{censuses},'method_sources',{{identity(which(mfilename)),identity(which('ProjectNativeScientificPayload_v3')),identity(which('ProjectPointQualificationFacts_v3')),identity(which('EssentialBranchSolutionFile_v3'))}}, ...
 'new_admissions',0,'new_maps',0,'new_ODE',0,'model_point_interface_scope','No dynamics, guards, resets, energy or simulator calls. Native identity, recorded-policy and serialization interfaces only.', ...
 'scope',options.Scope,'run_context',ctx.snapshot());
save(fullfile(folder,'publication.mat'),'publication','-v7');fprintf('NATIVE_NONEDGE_PUBLICATION_GREEN points%d edges0 maps0 ODE0\n',numel(records));
end
function verify(id),assert(isstruct(id)&&isequal(sort(fieldnames(id)),{'file';'sha256'})&&isfile(id.file)&&strcmp(RoundSHA256_v3(id.file),id.sha256),'NativePointSet:Source','Missing/changed or noncanonical source identity.');end
function id=identity(file),id=struct('file',file,'sha256',RoundSHA256_v3(file));end
