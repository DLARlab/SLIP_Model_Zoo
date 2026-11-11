function out=DescribePeriodicContinuationRequest_v3(value)
% Plain source-bound description; never a private-workspace restore format.
if isa(value,'function_handle')
 info=functions(value);assert(ismember(info.type,{'simple','scopedfunction'})&&isfield(info,'file')&&isfile(info.file), ...
  'PeriodicRequest:NamedCallback','Request callbacks must resolve to named MATLAB source files.');
 if isfield(info,'workspace')
  assert(all(cellfun(@(v)isempty(v)||(isstruct(v)&&isempty(fieldnames(v))),info.workspace)), ...
   'PeriodicRequest:CapturedWorkspace','A saved callback descriptor cannot certify or reconstruct a captured workspace.');
 end
 out=struct('schema','source-bound-named-function-v1','name',func2str(value),'file',info.file, ...
  'sha256',RoundSHA256_v3(info.file),'private_or_nested_workspace_restoration_claimed',false);
elseif isstruct(value)
 out=value;names=fieldnames(value);for k=1:numel(value),for j=1:numel(names),out(k).(names{j})=DescribePeriodicContinuationRequest_v3(value(k).(names{j}));end,end
elseif iscell(value)
 out=value;for k=1:numel(value),out{k}=DescribePeriodicContinuationRequest_v3(value{k});end
else
 assert(isnumeric(value)||islogical(value)||ischar(value)||isstring(value), ...
  'PeriodicRequest:UnknownClass','Only literal plain request values or registered named callbacks are described.');out=value;
end
C1ScientificDigest_v3(out);
end
