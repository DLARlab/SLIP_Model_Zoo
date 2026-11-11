function audit=AuditSavedSwingGuardFeatures_v3(o)
%AUDITSAVEDSWINGGUARDFEATURES_V3 Observe guard minima in exact saved orbits.
% Cases declare one MAT variable and an optional struct member path. All
% observations are empirical saved-trajectory features, not re-admission,
% validated all-root bounds, or a simulator-defect certificate.
required={'RunContext','Cases','AuthoritySources','SourceFiles','OutputFile', ...
    'MaximumDecodedBytes','MaximumAuditBytes','EventValueTolerance'};
assert(isequal(sort(fieldnames(o)),sort(required(:)))&&~isfile(o.OutputFile));
c=o.RunContext;c.check();assert(iscell(o.Cases)&&~isempty(o.Cases));
methods=cellfun(@(n)identity(which(n)),{mfilename,'SwingGuardFeatureAudit_v3', ...
    'HybridCycleData_v3','QuadrupedSchema_v3','GuardFunctions_v3','ContinuousDynamics_v3', ...
    'ResetMap_v3','HybridOrbit_v3','Trajectory_v3','C1ScientificDigest_v3','RoundSHA256_v3'},'UniformOutput',false);
assert(all(isfinite([o.MaximumDecodedBytes,o.MaximumAuditBytes,o.EventValueTolerance]))&& ...
    all([o.MaximumDecodedBytes,o.MaximumAuditBytes,o.EventValueTolerance]>0));
refs=uniqueRefs([reshape(cellfun(@(v)v.source,o.Cases,'UniformOutput',false),1,[]),reshape(o.AuthoritySources,1,[]),methods]);
assert(equal(uniqueRefs(o.SourceFiles),refs),'SavedGuardAudit:Readset','Register every saved case, authority and method.');
verifyAll(refs,c);rows=cell(numel(o.Cases),1);
for k=1:numel(o.Cases)
    c.check();request=o.Cases{k};assert(isequal(sort(fieldnames(request)),sort({'key';'source';'variable';'member_path'}))&& ...
        ischar(request.key)&&ischar(request.variable)&&iscell(request.member_path));
    row=struct('request',request,'status','not_loaded','failure',struct(), ...
        'resolved_negative_stationary_features',{{}},'new_admission_inferred',false);
    try
        verify(request.source);h=whos('-file',request.source.path);at=find(strcmp({h.name},request.variable));
        assert(isscalar(at)&&h(at).bytes<=o.MaximumDecodedBytes,'SavedGuardAudit:Allocation','Saved case remains HOLD beyond WHOS allocation.');
        row.variable_header=h(at);row.allocation_is_WHOS_estimate_not_RSS=true;
        z=load(request.source.path,request.variable);source=z.(request.variable);
        for j=1:numel(request.member_path)
            key=request.member_path{j};assert(isstruct(source)&&isscalar(source)&&ischar(key)&&isfield(source,key));source=source.(key);
        end
        row.features=SwingGuardFeatureAudit_v3(source,struct('LegIndices',1:4,'RunContext',c));
        for leg=1:4
            features=row.features.legs{leg}.stationary_features;
            for j=1:numel(features)
                feature=features{j};threshold=max(o.EventValueTolerance,feature.empirical_uncertainty);
                if feature.coarsening_consistent&&feature.value < -threshold
                    row.resolved_negative_stationary_features{end+1}=feature;
                end
            end
        end
        row.status='saved_empirical_observations_only';verify(request.source);clear z source;
    catch err,row.status='unknown_or_unavailable_case_HOLD';row.failure=struct('identifier',err.identifier,'message',err.message,'stack',err.stack);end
    rows{k}=row;checkpoint();
end
verifyAll(refs,c);checkpoint();
assert(c.snapshot().map_attempts==0&&c.snapshot().map_unfinished==0);
fprintf('SAVED_SWING_GUARD_AUDIT_CLOSED cases%d maps0ODE0 empiricalOnly1\n',numel(rows));
    function checkpoint()
        audit=struct('schema','exact-saved-native-swing-guard-feature-audit-v1','cases',{rows}, ...
            'authority_sources',{o.AuthoritySources},'methods',{methods},'event_value_tolerance',o.EventValueTolerance, ...
            'negative_feature_rule','Consistent coarsening and value below minus max(event tolerance, empirical uncertainty). This is an empirical signal, not a validated bound or detector replay.', ...
            'new_maps',0,'new_ODE',0,'resets_applied',0,'flow_and_guard_value_counts_not_instrumented',true, ...
            'new_qualification_edge_or_missed_event_proof_claimed',false,'run_context',c.snapshot());
        save(o.OutputFile,'audit','-v7');assert(identity(o.OutputFile).bytes<=o.MaximumAuditBytes);
        for pass=1:2,back=load(o.OutputFile,'audit');assert(equal(back.audit,audit));end
    end
end
function v=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);v=struct('path',char(java.io.File(p).getCanonicalPath()),'sha256',RoundSHA256_v3(p),'bytes',d.bytes);end
function verify(v),assert(isequal(identity(v.path),v),'SavedGuardAudit:Changed','An exact saved source or method changed.');end
function verifyAll(refs,c),for k=1:numel(refs),c.check();verify(refs{k});end,end
function yes=equal(a,b),yes=isequaln(a,b)&&strcmp(C1ScientificDigest_v3(a),C1ScientificDigest_v3(b));end
function out=uniqueRefs(refs),refs=reshape(refs,1,[]);[~,order]=sort(cellfun(@(v)v.path,refs,'UniformOutput',false));refs=refs(order);out={};for k=1:numel(refs),if k>1&&strcmp(refs{k}.path,refs{k-1}.path),assert(isequal(refs{k},refs{k-1}));else,out{end+1}=refs{k};end,end;end
