function [retained,dispositions]=ProjectPointQualificationFacts_v3(value,fieldPath)
%PROJECTPOINTQUALIFICATIONFACTS_V3 Exact selected metadata, no size filtering.
% The caller selects and source-binds the qualification fields. Every numeric
% value and every cell/struct member is inspected and retained, independent
% of length. Unknown classes/callbacks refuse, including inside large tables.
% Native orbit/trajectory storage belongs to EssentialBranchSolutionFile_v3;
% this utility does not trim native objects, classify, admit or replay them.
if nargin<2,fieldPath='qualification';end
assert(ischar(fieldPath)&&isrow(fieldPath));
[retained,dispositions]=visit(value,fieldPath,0);
end

function [out,rows]=visit(value,path,depth)
assert(depth<=128,'PointFacts:Depth','Unknown excessive metadata depth.');rows=cell(0,1);
if isnumeric(value)||islogical(value)||ischar(value)||isstring(value),out=value;return,end
if iscell(value)
 out=cell(size(value));for k=1:numel(value),[out{k},next]=visit(value{k},sprintf('%s{%d}',path,k),depth+1);rows=[rows;next];end;return %#ok<AGROW>
end
if isstruct(value)
 out=value;names=fieldnames(value);for k=1:numel(value),for j=1:numel(names),name=names{j};[out(k).(name),next]=visit(value(k).(name),sprintf('%s(%d).%s',path,k,name),depth+1);rows=[rows;next];end,end;return %#ok<AGROW>
end
if isa(value,'function_handle')
 info=functions(value);assert(strcmp(func2str(value),'ode45')&&strcmp(info.function,'ode45') ...
  &&ismember(info.type,{'simple','classsimple'})&&strcmp(info.file,which('ode45')), ...
  'PointFacts:UnknownCallback','Unknown runtime callback at %s requires explicit source-factory review.',path);
 if strcmp(info.type,'classsimple'),assert(isfield(info,'class')&&strcmp(info.class,'HybridSimulator_v3'),'PointFacts:CallbackClass','Unknown method scope.');end
 assert(~isfield(info,'workspace')||isempty(info.workspace),'PointFacts:CallbackWorkspace','Captured workspace is not silently projected.');
 out=struct('source_class','function_handle','name','ode45','literal_functions_metadata',info,'closure_available',false);
 rows={struct('field_path',path,'action','verified_named_ode45_handle_represented_by_literal_metadata','original_class','function_handle')};return
end
if strcmp(class(value),'FiniteDifferenceJacobian_v3')||strcmp(class(value),'ValidSidedFiniteDifferenceJacobian_v3')
 assert(isscalar(value));names=properties(value);
 expected={'Method','RelativeStep','MinimumStep','MaximumStep','CheckFinite','FailurePolicy'};
 if strcmp(class(value),'ValidSidedFiniteDifferenceJacobian_v3'),expected=[expected,{'DeadlineUnixSeconds','DeadlineMonotonicNs','MaximumHalvings'}];end
 assert(isequal(sort(names),sort(expected(:))),'PointFacts:FDProperties','Unknown derivative settings require explicit review.');
 out=struct('runtime_class',class(value),'properties',struct());
 for k=1:numel(names),v=value.(names{k});assert(isnumeric(v)||islogical(v)||ischar(v)||isstring(v),'PointFacts:FDValue','Derivative settings must be literal numeric/text values.');out.properties.(names{k})=v;end
 rows={struct('field_path',path,'action','known_derivative_value_object_all_public_settings_retained','original_class',class(value))};return
end
error('PointFacts:UnknownClass','Unknown metadata class %s at %s; native objects and opaque captures require a separate explicit contract.',class(value),path);
end
