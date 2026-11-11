function report=VerticalPronkLinearMapRegression_v3(options)
% Native kernel and formula controls; no periodic orbit admission is implied.
assert(isa(options.RunContext,'NumericalRunContext_v3'));
c=options.RunContext;c.check();before=c.snapshot();
p=[10;10;20;20;1;1;0;0;2;.5];
rootHeight=1+.5*(pi/(2*sqrt(20)))^2;
cases={struct('height',rootHeight,'parameter',p), ...
 struct('height',4.20410160359283,'parameter',p), ...
 struct('height',1.4,'parameter',[8;8;12;12;1.2;1.2;0;0;3;.5])};
rows=cell(size(cases));
for k=1:numel(cases)
 c.check();s=cases{k};rows{k}=VerticalPronkLinearMap_v3(s.height,s.parameter,c,struct());
 assert(rows{k}.computed&&rows{k}.acquisition_linear_diagnostic_qualified, ...
  'VerticalPronkRegression:NativeKernel','Analytic structure or independent native kernel control failed.');
 assert(~rows{k}.native_return_conformance_verified&&~rows{k}.physical_cycle_admission_performed ...
  &&~rows{k}.criticality_certified&&~rows{k}.simple_bifurcation_theorem_applied);
 assert(rows{k}.counts.actual_Poincare_entries==0&&rows{k}.counts.linear_ODE_completed==1);
end
values=rows{1}.all_energy3_values;
assert(min(abs(values-1))<1e-8&&min(abs(values+1))<1e-8&&min(abs(values))<1e-10, ...
 'VerticalPronkRegression:CosRoot','Retain simultaneous positive/negative-unit and zero modes at the cos root.');
fine=VerticalPronkLinearMap_v3(rootHeight,p,c,struct('MaxStep',.00025,'RelTol',2e-13,'AbsTol',2e-15));
assert(fine.acquisition_linear_diagnostic_qualified);
matrixDifference=norm(rows{1}.energy3_matrix-fine.energy3_matrix,inf);
assert(matrixDifference<1e-8,'VerticalPronkRegression:Profile','Linear phase profiles disagree.');
badParameter=p;badParameter(1)=9;
badRest=p;badRest(7)=.1;
refusals={refuse(@()VerticalPronkLinearMap_v3(1,p,c,struct()),'VerticalPronk:HeightDomain'), ...
 refuse(@()VerticalPronkLinearMap_v3(20,p,c,struct()),'VerticalPronk:HeightDomain'), ...
 refuse(@()VerticalPronkLinearMap_v3(2,badParameter,c,struct()),'VerticalPronk:Parameters'), ...
 refuse(@()VerticalPronkLinearMap_v3(2,badRest,c,struct()),'VerticalPronk:Parameters'), ...
 refuse(@()VerticalPronkLinearMap_v3(2,p,c,struct('NativeRelativeSteps',.2)),'VerticalPronk:DifferenceSteps')};
after=c.snapshot();assert(after.map_attempts==before.map_attempts);
report=struct('schema','vertical-pronk-linear-native-kernel-regression-v1','passed',true, ...
 'method_source',source(which('VerticalPronkLinearMap_v3')),'test_source',source([mfilename('fullpath'),'.m']), ...
 'cases',{rows},'fine_profile',fine,'matrix_profile_difference',matrixDifference, ...
 'refusals',{refusals},'new_Poincare_entries',after.map_attempts-before.map_attempts, ...
 'run_context',after,'scope','Native model-point kernel, exact-family formulas and one linear 2x2 ODE per profile only. No physical return, admitted PIP, child branch, theorem or global coverage.');
if isfield(options,'OutputFile')&&~isempty(options.OutputFile)
 assert(~isfile(options.OutputFile));folder=fileparts(options.OutputFile);if ~isfolder(folder),mkdir(folder);end
 file=[tempname(folder),'.mat'];save(file,'report','-v7.3');movefile(file,options.OutputFile);
end
fprintf('VERTICAL_PRONK_REGRESSION passed%d maps%d profiles%d native_kernel_max%.3g\n',report.passed,report.new_Poincare_entries,numel(rows)+1,max(cellfun(@(v)v.native_kernel_point_conformance.maximum_normalized_kernel_error,rows)));
end
function out=refuse(f,identifier)
try,f();catch err,assert(strcmp(err.identifier,identifier),'VerticalPronkRegression:WrongRefusal','Expected %s; got %s.',identifier,err.identifier);out=struct('identifier',err.identifier,'message',err.message);return;end
error('VerticalPronkRegression:MissingRefusal','Expected %s.',identifier);
end
function id=source(file),id=struct('path',file,'sha256',RoundSHA256_v3(file));end
