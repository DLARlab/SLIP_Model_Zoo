function report=GaitPairConventionRegression_v3(destination)
%GAITPAIRCONVENTIONREGRESSION_V3 Current H/F on real saved physical cycles.
% This is fresh classification of retained trajectories, not fresh periodic
% admission or a replay of their full hybrid dynamics. Native local flight
% reconstruction inside the classifier retains its usual uncertainty audit.
if nargin<1,destination='';end
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);V3AddPaths_v3(root);
folder=fullfile(root,'P1_Single_Flight_Phase_Continua','Bifurcation_Audits', ...
    'Strict_Contact_Results','Validated_Generic_Principal_Points');
files={fullfile(folder,'H_Amplitude_005','C1_H_10_20_2.mat'), ...
    fullfile(folder,'C1_F_10_20_2.mat')};
expected=["F","H"];historical=["H","F"];records=cell(1,2);
for k=1:2
    hash=RoundSHA256_v3(files{k});source=load(files{k},'solutions');
    orbit=source.solutions{1}.orbit;data=HybridCycleData_v3.unpack(orbit);
    % The fixture condition is independent of the label decision: the old H
    % really has hind motion spread, while the old F has fore motion spread.
    angle=data.state(:,data.schema.Leg.AngleIndices);
    raw=[max(abs(angle(:,1)-angle(:,2))),max(abs(angle(:,3)-angle(:,4)))];
    if k==1,assert(raw(1)>1e-4&&raw(2)<1e-10,'GaitPairConvention:Fixture','Expected hind spread and synchronized fore angles.');
    else,assert(raw(1)<1e-10&&raw(2)>1e-4,'GaitPairConvention:Fixture','Expected synchronized hind and fore spread angles.');end
    result=GaitIdentification_v3(orbit);
    assert(result.status=="classified",'GaitPairConvention:Status','A retained cycle lost classification: %s',result.reason);
    assert(result.validated_gait_type==expected(k),'GaitPairConvention:Label','Expected current %s from historical %s.',expected(k),historical(k));
    assert(result.half_bounding_crosswalk.historical_H_maps_to=="F"&& ...
        result.half_bounding_crosswalk.historical_F_maps_to=="H");
    assert(strcmp(hash,RoundSHA256_v3(files{k})),'GaitPairConvention:Mutation','Read-only fixture changed.');
    records{k}=struct('source',files{k},'sha256',hash,'historical_label',historical(k), ...
        'expected_current_label',expected(k),'raw_angle_spread_hind_fore',raw, ...
        'classification',result);
end
[~,version]=GaitSemanticTable_v3();
report=struct('passed',true,'fixture_count',2,'contract_version',version, ...
    'records',{records},'scope','Fresh default classification of real saved cycles; source hashes unchanged. No independent physical admission, ancestry or coverage claim.');
if ~isempty(destination),save(destination,'report','-v7.3');end
disp(struct('passed',report.passed,'fixture_count',report.fixture_count,'contract_version',version));
end
