function audit=WriteEssentialBranchView_v3(o)
%WRITEESSENTIALBRANCHVIEW_V3 Write an ordered induced view of an essential graph.
% No new admission, alias or physical edge is inferred. Excluded relations
% retain their source indices in the returned audit.
assert(isequal(sort(fieldnames(o)),sort({'RunContext';'Source';'Indices'; ...
    'OutputFile';'MaximumBytes';'DisplayName'})));
c=o.RunContext;c.check();verify(o.Source);assert(~isfile(o.OutputFile));
methods=cellfun(@(n)identity(which(n)),{mfilename,'EssentialBranchSolutionFile_v3', ...
    'C1ScientificDigest_v3','RoundSHA256_v3','HybridOrbit_v3','RecordedReturnPolicy_v3', ...
    'OrbitContentIdentity_v3','QuadrupedSchema_v3'},'UniformOutput',false);
ix=EssentialBranchSolutionFile_v3.index(o.Source.path);selected=o.Indices(:);n=numel(selected);
assert(n>0&&all(selected==fix(selected)&selected>=1&selected<=numel(ix.points))&&all(diff(selected)>0));
map=zeros(numel(ix.points),1);map(selected)=1:n;
[orbits,reports,metadata]=EssentialBranchSolutionFile_v3.loadSolutions(o.Source.path,selected);
records=cell(n,1);rebasing=cell(n,1);
for k=1:n
    c.check();
    before=EssentialBranchSolutionFile_v3.project(orbits{k},reports{k},metadata{k},ix.points{selected(k)}.provenance);
    v=before;v.context.expected_index=k;v.metadata.edge_enabled=false;v.metadata.edge_from=[];
    if isfield(v.context,'physical_edge_provenance'),v.context=rmfield(v.context,'physical_edge_provenance');end
    records{k}=v;rebasing{k}=struct('source_index',selected(k),'view_index',k, ...
        'original_metadata',before.metadata,'original_context',before.context);
end
branch=ix.metadata;branch.role='induced-essential-branch-view';branch.displayname=o.DisplayName;
excluded=struct();
for field={'physical_edges','record_equalities','qualified_aliases','numerical_seams'}
    name=field{1};kept=cell(0,1);omitted=cell(0,1);
    for k=1:numel(ix.metadata.(name))
        original=ix.metadata.(name){k};e=original;
        if map(e.from)==0||map(e.to)==0,omitted{end+1,1}=original;continue,end
        e.from=map(original.from);e.to=map(original.to);
        if strcmp(name,'physical_edges')
            if strcmp(e.provenance.kind,'new_native_corrector')
                e.provenance.source_from=e.from;e.provenance.source_to=e.to;
            end
            v=records{e.to};v.metadata.edge_enabled=true;v.metadata.edge_from=e.from;
            v.context.physical_edge_provenance=e.provenance;records{e.to}=v;
        elseif strcmp(name,'numerical_seams')
            parent=cellfun(@(p)p.to==original.from,ix.metadata.physical_edges);
            assert(nnz(parent)==1&&map(ix.metadata.physical_edges{find(parent)}.from)>0, ...
                'EssentialView:SeamParent','Include the earned seam parent explicitly; a view cannot invent its incoming witness.');
        end
        kept{end+1,1}=e;
    end
    branch.(name)=kept;excluded.(name)=omitted;
end
branch.source_versions=[branch.source_versions(:);{struct('file',o.Source.path,'sha256',o.Source.sha256)}];
out=EssentialBranchSolutionFile_v3.writeProjections(o.OutputFile,branch,records,o.MaximumBytes);
for pass=1:2
    c.check();[a,b,d]=EssentialBranchSolutionFile_v3.loadSolutions(o.OutputFile,(1:n).');
    for k=1:n
        c.check();
        actual=EssentialBranchSolutionFile_v3.project(a{k},b{k},d{k},out.points{k}.provenance);
        assert(equal(actual,records{k}));
    end
end
verify(o.Source);for k=1:numel(methods),verify(methods{k});end
audit=struct('schema','ordered-induced-essential-branch-view-v1','source',o.Source, ...
    'dataset',identity(o.OutputFile),'master_indices',selected,'rebasing',{rebasing}, ...
    'excluded_source_relations',excluded,'point_count',n,'ordinary_edge_count',numel(out.edges), ...
    'two_complete_native_readbacks_equal',true,'new_admission_or_edge_inferred',false, ...
    'methods',{methods},'run_context',c.snapshot());
end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function v=identity(file),d=dir(file);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(file).getCanonicalPath()),'sha256',RoundSHA256_v3(file),'bytes',d.bytes);end
function verify(v),assert(isequal(identity(v.path),v),'EssentialView:Changed','A source or method changed.');end
