function result=RootProgressRegression_v3()
%ROOTPROGRESSREGRESSION_V3 An exception must not erase accepted progress.
fixture=InjectedProgressJacobian_v3();
solver=RootSolver_v3('Algorithm','fsolve','Jacobian',fixture, ...
    'ProvideJacobianToFsolve',true,'FunctionTolerance',1e-12);
[u,result]=solver.solve(@residual,1,[],[]);
assert(~result.converged);
assert(strcmp(result.fallbackSource,'last-accepted-iterate'));
assert(isequal(u,result.lastAcceptedIterate.coordinates));
assert(abs(u-1)>.1,'Accepted progress was replaced by the original seed.');
assert(isequal(result.originalSeedFallback,1));
assert(result.lastFiniteEvaluatedBase.residual_norm<result.lastAcceptedIterate.residual_norm, ...
    'Fixture must distinguish an evaluated better base from the accepted optimizer iterate.');
assert(result.bestAdmissibleCandidate.residual_norm<=result.lastFiniteEvaluatedBase.residual_norm);
assert(result.lastFailedProbe.derivative_probe);
assert(result.lastFailedProbe.coordinates>40);
assert(~result.lastFailedProbe.valid);
assert(~result.jacobianReliable,'An interrupted acquisition derivative is not a certificate.');
acquisition=RootSolver_v3('Algorithm','newton','ReuseJacobian',true, ...
    'InitialJacobian',1,'FunctionTolerance',1e-5,'ResidualAcceptanceTolerance',1e-5);
[~,acquired]=acquisition.solve(@(x)x-2,1,[],[]);
assert(acquired.converged&&~acquired.derivativeEvaluated);
assert(~acquired.jacobianReliable,'A supplied acquisition matrix is not a final derivative certificate.');
result.resourceRefusalControls=resourceRefusalControls();
result.energyMetadataControls=energyMetadataControls();
fprintf('RootProgressRegression_v3: PASS (seed %.9g, accepted %.9g, finite base %.9g)\n', ...
    result.originalSeedFallback,u,result.lastFiniteEvaluatedBase.coordinates);
end

function [f,info]=residual(u,~,~)
if u>40
    error('RootProgressRegression_v3:InjectedJacobianFailure', ...
        'Injected physical-evaluation failure during a derivative probe.');
end
f=u.^2-2;info=struct('valid',true);
end

function controls=resourceRefusalControls()
% Keep an accepted direct-Newton base even after a residual-growing step.
% Resource refusals stop at their first trial; physical domain refusals keep
% all registered fractions. These algebraic fixtures run no physical map.
ids={'RootSolver_v3:WallBudget','RootSolver_v3:MapEvaluationBudget','NumericalRunContext_v3:Deadline'};
cases=cell(size(ids));
for k=1:numel(ids)
    solver=RootSolver_v3('Algorithm','root-newton','ReuseJacobian',true,'InitialJacobian',1, ...
        'UseBroyden',true,'MaxIterations',3,'MaxWallSeconds',10, ...
        'FunctionTolerance',1e-12,'ResidualAcceptanceTolerance',1e-12);
    [u,report]=solver.solve(@(x)resourceResidual(x,ids{k}),1,[],[]);
    assert(~report.converged&&strcmp(report.primaryErrorIdentifier,ids{k})&&strcmp(report.status,'budget_refusal'));
    assert(u==2&&report.originalSeedFallback==1&&report.lastAcceptedIterate.coordinates==2&&report.acceptedNewtonIterations==1);
    assert(numel(report.output.iterationDiagnostics)==2&&numel(report.output.iterationDiagnostics{end}.trials)==1);
    trial=report.output.iterationDiagnostics{end}.trials{1};
    assert(strcmp(trial.identifier,ids{k})&&report.invalidTrialCount==1);
    assert(strcmp(report.finalizationErrorIdentifier,'RootSolver_v3:FullClosure'), ...
        'RootProgress:SecondaryClosure','Retain secondary closure evidence without masking the primary resource refusal.');
    cases{k}=struct('identifier',ids{k},'returned_coordinates',u,'report',report);
end
solver=RootSolver_v3('Algorithm','root-newton','ReuseJacobian',true,'InitialJacobian',1,'MaxIterations',2);
[~,physical]=solver.solve(@physicalDomainResidual,0,[],[]);
assert(strcmp(physical.primaryErrorIdentifier,'RootSolver_v3:RootNewtonDomainSafeguard'));
assert(numel(physical.output.iterationDiagnostics{end}.trials)==12);
fractions=cellfun(@(trial)trial.fraction,physical.output.iterationDiagnostics{end}.trials);
assert(isequal(fractions(:),2.^(-(0:11)).'));
controls=struct('passed',true,'cases',{cases},'physical_domain_control',physical, ...
    'scope','Algebraic callbacks test resource identity/progress and physical-domain identifier handling; no PoincareMap, ODE, orbit or admission.');
end
function [f,info]=resourceResidual(u,identifier)
if u==1,f=-1;elseif u==2,f=2;else,error(identifier,'Injected resource refusal before another physical map.');end
info=struct('valid',true,'full_physical_closure_norm',abs(f));
end
function [f,info]=physicalDomainResidual(u)
if u~=0,error('ContinuousDynamics_v3:TensileStance','Injected physical domain rejection.');end
f=-1;info=struct('valid',true);
end

function controls=energyMetadataControls()
% These algebraic evaluations never manufacture physical admissions.
expected={true,false,[]};rows=cell(3,1);
for k=1:3
    solver=RootSolver_v3('Algorithm','root-newton','ReuseJacobian',true, ...
        'InitialJacobian',1,'UseBroyden',true,'MaxIterations',3, ...
        'MaxWallSeconds',10,'FunctionTolerance',1e-12,'ResidualAcceptanceTolerance',1e-12);
    [u,report]=solver.solve(@(w)energyMetadataResidual(w,k),1,[],[]);
    assert(report.converged&&u==2);journal=report.iterationJournal;
    valid=journal([journal.valid]);assert(~isempty(valid));
    assert(all(arrayfun(@(row)isequal(row.energy_is_free,expected{k}),valid)), ...
        'RootProgress:EnergyDeclaration','The literal returned energy declaration was not retained.');
    if k<=2
        assert(all(arrayfun(@(row)isequal(row.diagnostic_info.energy_is_free,expected{k}),valid)));
    else
        assert(all(arrayfun(@(row)isempty(row.energy_is_free),valid)));
    end
    rows{k}=struct('expected',expected{k},'report',report);
end
p=zeros(11,1);p(11)=7;
known=EnergyJournalResidualFixture_v3(struct('energy_is_free',false,'energy_parameter_index',11));
selector=struct('reference',zeros(2,1),'normal',[0;1],'target',42);
freeParameter=ContinuationAdmissionResidual_v3(known,p,11,selector);
[r,freed]=freeParameter.evaluateWithInfo([2;42],[],[]);
assert(isequal(r,[0;0])&&isequal(freed.energy_is_free,true)&&freed.augmented_energy==42&&isempty(freed.energy_parameter_index));
uintKnown=EnergyJournalResidualFixture_v3(struct('energy_is_free',false,'energy_parameter_index',uint32(11)));
uintDeclaration=ContinuationAdmissionResidual_v3(uintKnown,p,11,selector);
[~,fromUint]=uintDeclaration.evaluateWithInfo([2;42],[],[]);
assert(isequal(fromUint.energy_is_free,true)&&fromUint.augmented_energy==42);
uintActive=ContinuationAdmissionResidual_v3(known,p,uint32(11),selector);
[~,toUint]=uintActive.evaluateWithInfo([2;42],[],[]);
assert(isequal(toUint.energy_is_free,true)&&toUint.augmented_energy==42);
captured=ContinuationAdmissionResidual_v3(known,p,11,[]);
[~,fixed]=captured.evaluateWithInfo(2,[],[]);
assert(isequal(fixed.energy_is_free,false)&&fixed.augmented_energy==7&&isempty(fixed.energy_parameter_index));
outer=ContinuationAdmissionResidual_v3(captured,p,11,selector);
[r,nestedFixed]=outer.evaluateWithInfo([2;42],[],[]);
assert(isequal(r,[0;0])&&isequal(nestedFixed.energy_is_free,false)&&nestedFixed.augmented_energy==7);
owned=EnergyJournalResidualFixture_v3(struct('energy_is_free',true,'energy_parameter_index',[]));
delegated=ContinuationAdmissionResidual_v3(owned,p,11,[]);
[~,innerFree]=delegated.evaluateWithInfo(3,[],[]);
assert(isequal(innerFree.energy_is_free,true)&&innerFree.augmented_energy==3);
observable=ContinuationAdmissionResidual_v3(owned,p,11,selector);
[~,freeWithObservable]=observable.evaluateWithInfo([3;42],[],[]);
assert(isequal(freeWithObservable.energy_is_free,true)&&freeWithObservable.augmented_energy==3, ...
    'RootProgress:ObservableEnergy','A nonphysical observable parameter overwrote the owned inner energy.');
unknown=ContinuationAdmissionResidual_v3(EnergyJournalResidualFixture_v3(struct()),p,11,selector);
[~,unregistered]=unknown.evaluateWithInfo([2;42],[],[]);assert(isempty(unregistered.energy_is_free));
malformed=ContinuationAdmissionResidual_v3(EnergyJournalResidualFixture_v3(struct('energy_is_free',{{true}})),p,11,[]);
rejected=false;try,malformed.evaluateWithInfo(2,[],[]);catch ex,rejected=strcmp(ex.identifier,'ContinuationAdmissionResidual_v3:EnergyMetadata');end
assert(rejected,'RootProgress:EnergyContainer','A malformed energy declaration was silently accepted.');
badIndex=ContinuationAdmissionResidual_v3(EnergyJournalResidualFixture_v3(struct('energy_is_free',false,'energy_parameter_index',{{11}})),p,11,[]);
indexRejected=false;try,badIndex.evaluateWithInfo(2,[],[]);catch ex,indexRejected=strcmp(ex.identifier,'ContinuationAdmissionResidual_v3:EnergyMetadata');end
assert(indexRejected,'RootProgress:EnergyIndexContainer','A malformed energy parameter index was silently accepted.');
badSolver=RootSolver_v3('Algorithm','root-newton','MaxIterations',1,'MaxWallSeconds',10);
rootRejected=false;
try
    [~,badReport]=badSolver.solve(@(w)energyMetadataResidual(w,4),1,[],[]);
    rootRejected=~badReport.converged&&(strcmp(badReport.primaryErrorIdentifier,'RootSolver_v3:EnergyMetadata') ...
        ||strcmp(badReport.finalizationErrorIdentifier,'RootSolver_v3:EnergyMetadata'));
catch ex,rootRejected=strcmp(ex.identifier,'RootSolver_v3:EnergyMetadata');end
assert(rootRejected,'RootProgress:RootEnergyContainer','Root silently accepted a malformed returned energy declaration.');
controls=struct('passed',true,'Root_cases',{rows},'freed_parameter',freed, ...
    'uint32_declared_energy_index',fromUint,'uint32_active_parameter_index',toUint, ...
    'captured_known',fixed,'nested_captured_known',nestedFixed,'owned_inner',innerFree, ...
    'nonphysical_observable',freeWithObservable,'undeclared',unregistered,'malformed_refused',rejected, ...
    'malformed_parameter_index_refused',indexRejected,'malformed_Root_declaration_refused',rootRejected, ...
    'new_physical_maps',0,'new_ODE',0,'new_physical_admissions',0);
end
function [f,info]=energyMetadataResidual(w,kind)
f=w-2;info=struct('valid',true,'full_physical_closure_norm',abs(f),'energy',100+w);
if kind==1,info.energy_is_free=true;info.augmented_energy=w;
elseif kind==2,info.energy_is_free=false;info.augmented_energy=99;
elseif kind==4,info.energy_is_free={true};end
end
