function [passed,proof]=CapturePeriodicSolutionReturn_v3(callback,orbit,report,limit,context,options)
% Invoke one registered named literal-return writer before compact projection.
% The writer cannot admit a return. FALSE is a storage/resource frontier.
assert(isa(callback,'function_handle')&&isstruct(options)&&isscalar(options));
info=functions(callback);
assert(ismember(info.type,{'simple','scopedfunction'})&&isfield(info,'file')&&isfile(info.file), ...
 'PeriodicReturnCapture:Callback','Use a named file or file-local callback.');
if isfield(info,'workspace'),assert(all(cellfun(@(v)isempty(v)||(isstruct(v)&&isempty(fieldnames(v))),info.workspace)), ...
 'PeriodicReturnCapture:Workspace','A capture writer must not close over mutable workspace state.');end
source=struct('file',info.file,'sha256',RoundSHA256_v3(info.file),'name',func2str(callback));
C1ScientificDigest_v3(options);before=nativeValue(orbit);
[~,policyBefore]=RecordedReturnPolicy_v3(report);limit.return_capture_options=options;
% Durability precedes an expired-clock or storage postcheck.
required=nargin(callback);if required<0,required=-required-1;end
assert(required>=4,'PeriodicReturnCapture:Interface','Writer receives literal orbit, report, plain limits/options and the same context.');
[passed,proof]=callback(orbit,report,limit,context);
assert(islogical(passed)&&isscalar(passed)&&isstruct(proof)&&isscalar(proof),'PeriodicReturnCapture:Result','The registered continuation invariant was refused.');
assert(isequaln(before,nativeValue(orbit)),'PeriodicReturnCapture:Mutation','The writer changed the native returned record.');
[~,policyAfter]=RecordedReturnPolicy_v3(report);
assert(isequaln(policyBefore.configuration,policyAfter.configuration),'PeriodicReturnCapture:PolicyMutation','The registered continuation invariant was refused.');
C1ScientificDigest_v3(proof);assert(strcmp(source.sha256,RoundSHA256_v3(source.file)),'PeriodicReturnCapture:SourceChanged','The registered continuation invariant was refused.');
proof.capture_writer_source=source;proof.native_admission_created=false;
proof.literal_return_capture_callback_passed=passed;
end
function out=nativeValue(v)
if isa(v,'HybridOrbit_v3')||isa(v,'Trajectory_v3')
 out=struct('source_class',class(v),'properties',struct());names=properties(v);
 for k=1:numel(names),out.properties.(names{k})=nativeValue(v.(names{k}));end
elseif isstruct(v)
 out=v;names=fieldnames(v);for k=1:numel(v),for j=1:numel(names),out(k).(names{j})=nativeValue(v(k).(names{j}));end,end
elseif iscell(v)
 out=v;for k=1:numel(v),out{k}=nativeValue(v{k});end
else,out=v;
end
end
