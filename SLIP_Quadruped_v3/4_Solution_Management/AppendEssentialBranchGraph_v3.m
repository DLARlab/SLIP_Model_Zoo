function audit=AppendEssentialBranchGraph_v3(o)
%APPENDESSENTIALBRANCHGRAPH_V3 Stage qualified occurrences with declared edges.
% This storage operation neither qualifies points nor identifies equal cycles.
% All additions must be NONEDGE records in an independently qualified carrier.
% Edges use local addition indices and explicit EssentialBranch provenance.
ctx=o.RunContext;ctx.check();
required={'RunContext','Source','Carrier','CarrierIndices','ComponentIDs', ...
    'Orders','Edges','ProofSources','OutputFile','MaximumBytes','DisplayName'};
assert(isequal(sort(fieldnames(o)),sort(required(:))));
inputs=[{o.Source,o.Carrier},reshape(o.ProofSources,1,[])];
methods=cellfun(@(n)identity(which(n)),{mfilename,'EssentialBranchSolutionFile_v3', ...
    'C1ScientificDigest_v3','RoundSHA256_v3','OrbitContentIdentity_v3','QuadrupedSchema_v3', ...
    'HybridOrbit_v3','RecordedReturnPolicy_v3'},'UniformOutput',false);
for k=1:numel(inputs),verify(inputs{k});end
assert(~isfile(o.OutputFile)&&~isempty(o.ProofSources));
sourceIndex=EssentialBranchSolutionFile_v3.index(o.Source.path);
carrierIndex=EssentialBranchSolutionFile_v3.index(o.Carrier.path);
indices=o.CarrierIndices(:);n=numel(indices);offset=numel(sourceIndex.points);
assert(n>0&&all(indices==fix(indices)&indices>=1&indices<=numel(carrierIndex.points))&&numel(unique(indices))==n);
assert(iscell(o.ComponentIDs)&&numel(o.ComponentIDs)==n&&numel(o.Orders)==n);
original=readRecords(o.Source.path,sourceIndex,ctx);records=original;
oldComponents=cellfun(@(v)v.metadata.component_identity,original,'UniformOutput',false);
assert(~any(ismember(o.ComponentIDs,oldComponents)),'EssentialAppend:Component','New components cannot silently join existing components.');
assert(isstruct(o.Edges)&&all(ismember({'from','to','provenance'},fieldnames(o.Edges))));
from=[];to=[];
if ~isempty(o.Edges)
    from=[o.Edges.from];to=[o.Edges.to];
    assert(all(from==fix(from)&to==fix(to)&from>=1&from<to&to<=n)&&numel(unique(to))==numel(to));
end
components=conncomp(graph(from,to,[],n));
for k=1:n
    assert(isequal(reshape(strcmp(o.ComponentIDs,o.ComponentIDs{k}),1,[]),components==components(k)), ...
        'EssentialAppend:Partition','Declared component identity must match actual added graph connectivity.');
end
for k=1:numel(o.Edges)
    e=o.Edges(k);p=e.provenance;
    assert(strcmp(p.kind,'historical_physical_edge')&&isequal(p.source_reference,reference(o.Carrier))&& ...
        p.source_from==indices(e.from)&&p.source_to==indices(e.to)&&strcmp(p.receipt_availability,'current')&& ...
        any(cellfun(@(v)isequal(p.receipt_reference,reference(v)),o.ProofSources)), ...
        'EssentialAppend:Receipt','Every stored edge must bind its exact carrier endpoints and a retained current receipt.');
end
rebasing=cell(n,1);
for k=1:n
    ctx.check();before=EssentialBranchSolutionFile_v3.projection(o.Carrier.path,indices(k));
    assert(~before.metadata.edge_enabled&&isempty(before.metadata.edge_from), ...
        'EssentialAppend:CarrierEdge','Use isolated carrier occurrences and declare every new edge separately.');
    record=before;record.metadata.component_identity=o.ComponentIDs{k};record.metadata.order=o.Orders(k);
    record.context.expected_index=offset+k;record.context.source_reference=reference(o.Carrier);
    record.context.source_index=indices(k);
    if isfield(record.context,'physical_edge_provenance'),record.context=rmfield(record.context,'physical_edge_provenance');end
    at=find([o.Edges.to]==k);
    if ~isempty(at)
        assert(isscalar(at));edge=o.Edges(at);
        assert(strcmp(o.ComponentIDs{edge.from},o.ComponentIDs{k})&&o.Orders(edge.from)<o.Orders(k));
        record.metadata.edge_enabled=true;record.metadata.edge_from=offset+edge.from;
        record.context.physical_edge_provenance=edge.provenance;
    end
    assert(equal(record.orbit,before.orbit)&&equal(record.report,before.report)&& ...
        equal(record.method,before.method)&&equal(record.policy,before.policy)&&strcmp(record.native_id,before.native_id));
    records{offset+k,1}=record;
    rebasing{k}=struct('carrier_index',indices(k),'current_index',offset+k, ...
        'native_id',record.native_id,'original_metadata',before.metadata,'original_context',before.context, ...
        'current_metadata',record.metadata,'current_context',record.context, ...
        'orbit_report_method_policy_unchanged',true,'source_to_base_alias_or_edge_inferred',false);
end
branch=sourceIndex.metadata;branch.displayname=o.DisplayName;
for k=1:numel(o.Edges)
    e=o.Edges(k);branch.physical_edges{end+1,1}=struct('from',offset+e.from,'to',offset+e.to, ...
        'component_identity',o.ComponentIDs{e.to},'provenance',e.provenance);
end
branch.source_versions=[branch.source_versions(:);{reference(o.Carrier)}];
out=EssentialBranchSolutionFile_v3.writeProjections(o.OutputFile,branch,records,o.MaximumBytes);
assert(numel(out.points)==offset+n&&numel(out.edges)==numel(sourceIndex.edges)+numel(o.Edges));
assert(isequal(out.record_projection_digests(:,1:offset),sourceIndex.record_projection_digests)&& ...
    equal(out.metadata.physical_edges(1:numel(sourceIndex.metadata.physical_edges)),sourceIndex.metadata.physical_edges));
for pass=1:2
    ctx.check();actual=readRecords(o.OutputFile,out,ctx);assert(equal(actual,records));clear actual;
end
for k=1:numel(inputs),ctx.check();verify(inputs{k});end
for k=1:numel(methods),verify(methods{k});end
audit=struct('schema','essential-branch-declared-occurrence-append-v1','source',o.Source, ...
    'carrier',o.Carrier,'proof_sources',{o.ProofSources},'methods',{methods},'dataset',identity(o.OutputFile), ...
    'old_point_count',offset,'added_point_count',n,'point_count',offset+n, ...
    'old_edge_count',numel(sourceIndex.edges),'added_edge_count',numel(o.Edges), ...
    'ordinary_edge_count',numel(out.edges),'rebasing',{rebasing}, ...
    'old_projection_digests',sourceIndex.record_projection_digests, ...
    'old_projections_and_edges_unchanged',true,'two_complete_native_readbacks_equal',true, ...
    'source_files_postguarded',true,'source_to_base_alias_or_edge_inferred',false, ...
    'point_qualification_or_historical_family_identity_established',false, ...
    'run_context',ctx.snapshot());
end
function records=readRecords(file,index,ctx)
ctx.check();
records=cell(numel(index.points),1);
[orbits,reports,metadata]=EssentialBranchSolutionFile_v3.loadSolutions(file,(1:numel(records)).');
for k=1:numel(records)
    ctx.check();
    records{k}=EssentialBranchSolutionFile_v3.project(orbits{k},reports{k},metadata{k},index.points{k}.provenance);
end
end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function ref=reference(v),ref=struct('file',v.path,'sha256',v.sha256);end
function ref=identity(file),d=dir(file);assert(isscalar(d)&&~d.isdir);ref=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function verify(v),actual=identity(v.path);assert(isequal(actual,v),'EssentialAppend:Changed','A source or proof changed.');end
