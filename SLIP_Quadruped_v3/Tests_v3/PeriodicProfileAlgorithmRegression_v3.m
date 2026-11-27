function result=PeriodicProfileAlgorithmRegression_v3(o)
% Real earned-edge public preparation; no synthetic admission or propagation.
% LegacyProfile supplies complete literal settings and solved-coordinate
% scale for the selected stored pair. Its two algorithms remain historical
% 'newton'; the positive control explicitly selects 'root-newton' in both.
c=o.RunContext;assert(isa(c,'NumericalRunContext_v3'));c.check();entry=c.snapshot();
assert(entry.map_attempts==0&&isfolder(o.ScratchParent)&&~isfile(o.OutputFile)&&isfolder(fileparts(o.OutputFile)));
source=identity(o.SourceFile);legacy=o.LegacyProfile;
assert(strcmp(legacy.SolverOptions.Algorithm,'newton')&&strcmp(legacy.SeedSolverOptions.Algorithm,'newton'));
validated=PeriodicContinuationNumericalProfile_v3(legacy);
assert(isequaln(validated,legacy),'ProfileAlgorithmTest:LegacyChanged','Validation must preserve literal historical settings.');
scratch=canonical(tempname(o.ScratchParent));assert(mkdir(scratch));
base=struct('PrepareOnly',true,'Algorithm','root-newton','NumericalProfile',legacy,'RunContext',c, ...
    'Symmetry','left-right','MaxWallSeconds',90,'TrialSeconds',30,'DerivativeMethod','valid-sided', ...
    'FiniteDifferenceSteps',1e-8,'ExperimentWindow',o.ExperimentWindow);
positive=legacy;positive.SolverOptions.Algorithm='root-newton';positive.SeedSolverOptions.Algorithm='root-newton';
negative={};
negative{end+1}=refuse(base,'both-historical-algorithms','PeriodicContinuation:ProfileAlgorithm');
primaryMismatch=base;primaryMismatch.NumericalProfile=positive;primaryMismatch.NumericalProfile.SolverOptions.Algorithm='newton';
negative{end+1}=refuse(primaryMismatch,'primary-mismatch','PeriodicContinuation:ProfileAlgorithm');
seedMismatch=base;seedMismatch.NumericalProfile=positive;seedMismatch.NumericalProfile.SeedSolverOptions.Algorithm='newton';
negative{end+1}=refuse(seedMismatch,'seed-mismatch','PeriodicContinuation:ProfileAlgorithm');
container=base;container.NumericalProfile=positive;container.NumericalProfile.SolverOptions.Algorithm={'newton','root-newton'};
negative{end+1}=refuse(container,'algorithm-container','PeriodicProfile:SolverMethod');
options=base;options.NumericalProfile=positive;
prepared=ContinuePeriodicBranch_v3(fullfile(scratch,'positive.mat'),o.SourceFile,o.PointIndices,options);
assert(prepared.prepared&&prepared.new_maps==0&&prepared.new_ODE==0&&~prepared.new_admission_or_qualification_performed);
assert(strcmp(prepared.configuration.method.Algorithm,'root-newton')&& ...
    strcmp(prepared.configuration.method.NumericalProfile.SolverOptions.Algorithm,'root-newton')&& ...
    strcmp(prepared.configuration.method.NumericalProfile.SeedSolverOptions.Algorithm,'root-newton')&& ...
    strcmp(prepared.actual_root_properties.Algorithm,'root-newton'), ...
    'ProfileAlgorithmTest:ActualMismatch','Configured and actual algorithms must agree through public preparation.');
withoutProfile=rmfield(base,'NumericalProfile');
negative{end+1}=refuse(withoutProfile,'unchanged-no-profile-prepare-contract','PeriodicContinuation:PrepareProfile');
assert(isequaln(PeriodicContinuationNumericalProfile_v3(legacy),legacy));
assert(isequal(identity(o.SourceFile),source));finish=c.snapshot();assert(finish.map_attempts==0&&finish.map_unfinished==0);
result=struct('schema','public-periodic-profile-algorithm-zero-map-regression-v1','passed',true, ...
    'source',source,'point_indices',o.PointIndices,'legacy_profile_literal_preserved',true, ...
    'legacy_profile',legacy,'explicit_root_profile',positive,'negative_controls',{negative}, ...
    'positive_prepared',prepared,'new_maps',0,'new_ODE',0,'new_admission_or_qualification_performed',false, ...
    'run_context',finish,'source_epochs',{{identity(which('ContinuePeriodicBranch_v3')), ...
    identity(which('PeriodicContinuationNumericalProfile_v3')),identity(which('RootSolver_v3')),identity([mfilename('fullpath') '.m'])}});
save(o.OutputFile,'result','-v7');for pass=1:2,z=load(o.OutputFile,'result');assert(isequaln(z.result,result));end
rmdir(scratch,'s');
fprintf('PERIODIC_PROFILE_ALGORITHM_GREEN actualroot-newton legacyPreserved1 refusals%d newMaps0 newODE0\n',numel(negative));

    function row=refuse(options,label,expected)
        output=fullfile(scratch,[label '.mat']);actual='';returned=struct();
        try,returned=ContinuePeriodicBranch_v3(output,o.SourceFile,o.PointIndices,options);
        catch err,actual=err.identifier;end
        after=c.snapshot();assert(after.map_attempts==0&&after.map_unfinished==0);
        if isempty(actual)&&isfield(returned,'actual_root_properties')
            fprintf('PERIODIC_PROFILE_ALGORITHM_RED expected%s returnedAlgorithm%s newMaps%d\n',expected,returned.actual_root_properties.Algorithm,returned.new_maps);
        end
        assert(strcmp(actual,expected),'ProfileAlgorithmTest:ExpectedRefusal','%s expected%s actual%s.',label,expected,actual);
        assert(~isfile(output),'ProfileAlgorithmTest:Output','Refused preparation must not publish a branch.');
        row=struct('label',label,'expected',expected,'actual',actual,'passed',true,'new_maps',0);
    end
end
function p=canonical(p),p=char(java.io.File(p).getCanonicalPath());end
function ref=identity(p),d=dir(p);assert(isscalar(d)&&~d.isdir);ref=struct('path',canonical(p),'bytes',d.bytes,'sha256',RoundSHA256_v3(p));end
