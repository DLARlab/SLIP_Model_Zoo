function facts=SelectRootCorrectionEvidence_v3(rootInfo,context)
%SELECTROOTCORRECTIONEVIDENCE_V3 Preserve distinct native optimizer roles.
% Complete native-payload inspection precedes responsibility-based selection.
% These are residual/root observations, never independent orbit admissions or
% Floquet/rank certificates. Missing roles remain explicitly missing.
assert(isstruct(rootInfo)&&isscalar(rootInfo)&&isa(context,'NumericalRunContext_v3'));context.check();
[plain,census]=ProjectNativeScientificPayload_v3(rootInfo,context);
assert(census.all_members_traversed_without_size_filter);
fields={'state','fullState','parameter','mode','residual','residualNorm','exitflag','solver','message','errorIdentifier','converged', ...
 'status','primaryConverged','primaryMessage','primaryErrorIdentifier','primaryExitflag','finalizationMessage','finalizationErrorIdentifier', ...
 'finalJacobian','jacobianReliable','jacobianDiagnostics','selectedFiniteDifferenceSteps','perColumnReliability','derivativeModel','derivativeEvaluated','jacobianCertificateScope', ...
 'originalSeedFallback','initialGuess','fallbackSource','lastAcceptedIterate','lastFiniteEvaluatedBase','bestAdmissibleCandidate','lastFailedProbe','lastFailedEvaluation','candidateAdmissibilityScope', ...
 'selectedAttempt','candidateModes','selectedMode','modeResolution','stateScale','parameterScale', ...
 'functionEvaluationCount','mapEvaluationCount','cacheHitCount','invalidEvaluationCount','jacobianEvaluationCount','acceptedNewtonIterations','invalidTrialCount', ...
 'broydenUpdateCount','validEvaluationCount','elapsedSeconds','cyclicEventSignature','sectionRelativeSignature','eventClusterSignature'};
selected=struct();present=false(size(fields));for k=1:numel(fields),name=fields{k};if isfield(plain,name),present(k)=true;selected.(name)=plain.(name);end,end
roles={'originalSeedFallback','initialGuess','lastAcceptedIterate','lastFiniteEvaluatedBase','bestAdmissibleCandidate','lastFailedProbe','lastFailedEvaluation'};roleFacts=struct();
for k=1:numel(roles)
 name=roles{k};value=[];has=isfield(plain,name);if has,value=plain.(name);end
 roleFacts.(name)=struct('literal_source_field',name,'field_present',has,'value',value,'independently_admitted',false,'recovery_eligibility_created',false);
end
journal=struct([]);if isfield(plain,'iterationJournal'),journal=plain.iterationJournal;end
first=[];best=[];last=[];acceptedCount=0;acceptedIndices=[];
if ~isempty(journal)
 assert(isstruct(journal)&&all(isfield(journal,{'valid','derivative_probe','kind','residual_norm'})));
 acceptedIndices=find([journal.valid]&~[journal.derivative_probe]&strcmp({journal.kind},'accepted-iterate'));acceptedCount=numel(acceptedIndices);
 if acceptedCount>0,first=journal(acceptedIndices(1));values=[journal(acceptedIndices).residual_norm];[~,relative]=min(values);best=journal(acceptedIndices(relative));last=journal(acceptedIndices(end));end
end
J=[];if isfield(plain,'finalJacobian'),J=plain.finalJacobian;end
matrixFacts=struct('source_field','finalJacobian','matrix_shape',size(J),'singular_values',[],'rank_conclusion_made',false,'root_derivative_is_Floquet_operator',false);
if ~isempty(J)&&isnumeric(J)&&all(isfinite(J),'all'),matrixFacts.singular_values=svd(J);end
diagnostics={};if isfield(plain,'invalidEvaluationDiagnostics'),diagnostics=plain.invalidEvaluationDiagnostics;end
attemptFacts={};if isfield(rootInfo,'attempts')&&~isempty(rootInfo.attempts)
 assert(isstruct(rootInfo.attempts));attemptFacts=cell(size(rootInfo.attempts));
 for k=1:numel(rootInfo.attempts)
  chosen=isfield(rootInfo,'selectedAttempt')&&isequal(rootInfo.selectedAttempt,k);
  attemptFacts{k}=struct('literal_source_field','attempts','source_attempt_index',k,'selected_in_outer_result',chosen,'evidence',SelectRootCorrectionEvidence_v3(rootInfo.attempts(k),context));
 end
end
facts=struct('schema','native-root-correction-selected-evidence-v1','selected_root_fields',selected,'selected_field_names',{fields(present)},'explicitly_absent_selected_field_names',{fields(~present)}, ...
 'distinct_native_roles',roleFacts,'first_valid_nonprobe_accepted_iterate',first,'best_valid_nonprobe_accepted_iterate',best,'last_valid_nonprobe_accepted_iterate',last, ...
 'accepted_journal_source_indices',acceptedIndices,'accepted_journal_row_count',acceptedCount,'complete_journal_row_count',numel(journal),'all_invalid_evaluation_diagnostics',{diagnostics},'matrix_observations',matrixFacts,'per_native_mode_attempt_evidence',{attemptFacts}, ...
 'complete_native_root_payload_census',census,'complete_plain_root_payload_digest',C1ScientificDigest_v3(plain),'source_root_field_names',{fieldnames(rootInfo)}, ...
 'unselected_root_field_names',{setdiff(fieldnames(plain),fields)},'unselected_responsibility','Complete traversal precedes selection; duplicate native orbit/report captures and full iteration tapes are omitted. Actual seed, accepted, finite-base, best-candidate and failed-probe/evaluation roles remain separate literal source fields.', ...
 'new_admission',false,'recovery_eligibility_created',false,'mathematical_rank_or_Floquet_certificate_created',false,'new_maps',0,'new_ODE',0);
facts=ProjectPointQualificationFacts_v3(facts);
end
