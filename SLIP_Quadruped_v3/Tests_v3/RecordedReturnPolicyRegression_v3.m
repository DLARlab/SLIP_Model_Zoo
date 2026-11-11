function report=RecordedReturnPolicyRegression_v3()
%RECORDEDRETURNPOLICYREGRESSION_V3 Service serialization preserves policy API.
% RecordedReturnPolicy is hash-bound by retained research cores. Its live
% residual contract remains intact; the service separates omitted metadata.
    expected=BLMarkedApexReturnPolicy_v3(struct('BLTouchdownsPerReturn',2,'TimeTolerance',5e-11));
    [~,serialized]=PeriodicSolutionSolver_v3(struct(),struct('Residual',struct('Map',[]), ...
        'Coordinates',1,'AugmentedParameter',ones(10,1),'TraceFailure',false));
    assert(isempty(serialized.options.Residual)&&isfield(serialized,'delegated_residual_description'), ...
        'RecordedReturnPolicyRegression_v3:SerializationSchema', ...
        'Omitted delegated residual metadata must not occupy the live Residual contract.');
    r=serialized;r.correction_return_policy=expected;
    r.seed=struct('return_policy','BL-marked-apex-return');
    [policy,evidence]=RecordedReturnPolicy_v3(r);
    assert(evidence.complete,'RecordedReturnPolicyRegression_v3:SanitizedDelegation', ...
        'Service serialization lost the complete configured correction policy.');
    assert(isa(policy,'BLMarkedApexReturnPolicy_v3')&&policy.BLTouchdownsPerReturn==2&&policy.TimeTolerance==5e-11);
    broken=r;broken.options.Residual=struct('Map',struct());
    [~,invalid]=RecordedReturnPolicy_v3(broken);
    assert(~invalid.complete,'A malformed live delegated residual silently fell back to another policy.');
    named=r;named.options.Residual=[];named.correction_return_policy='BL-marked-apex-return';
    [~,incomplete]=RecordedReturnPolicy_v3(named);assert(~incomplete.complete);
    report=struct('passed',true,'sanitized_actual_policy',evidence, ...
        'malformed_live_delegation_rejected',~invalid.complete,'policy_name_only_rejected',~incomplete.complete);
    fprintf('RecordedReturnPolicyRegression_v3: PASS\n');
end
