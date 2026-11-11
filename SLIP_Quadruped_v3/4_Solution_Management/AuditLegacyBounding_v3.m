function audit=AuditLegacyBounding_v3(repositoryRoot)
%AUDITLEGACYBOUNDING_V3 Native read-only audit of protected legacy predictors.
if nargin<1,repositoryRoot=fileparts(V3Root_v3());end
folder=fullfile(repositoryRoot,'SLIP_Quadruped','P1_Breaking_Symmetries_Leads_to_Diverse_Qudrupedal_Gaits','1_Roadmap');
p=[10;10;20;20;1;1;0;0;2;.5];s=QuadrupedSchema_v3.shared();e=s.expandParameters(p);
audit=struct('schema','legacy-bounding-coverage-contract-v1','families',struct(), ...
    'observable','row1: horizontal velocity at saved initial flight apex; not mean drift', ...
    'flight_definition','Circular connected positive-duration intervals with all four legs swinging; reconstructed from scheduled TD/LO only.', ...
    'acceptance_scope','Legacy schedules and initial geometry are predictor diagnostics, never native trajectory/periodic admission.');
first=cell(2,1);names={'BG','BE'};
for n=1:2
    name=names{n};file=fullfile(folder,['BD1_20_2_',name,'.mat']);before=RoundSHA256_v3(file);
    z=load(file);assert(isequal(fieldnames(z),{'results'}),'AuditLegacyBounding:Schema','Expected only results.');a=z.results;
    assert(size(a,1)==29&&all(isfinite(a),'all'),'AuditLegacyBounding:Rows','Expected finite 29-row data.');
    N=size(a,2);counts=zeros(1,N);minimum=zeros(1,N);posture=strings(1,N);
    for k=1:N
        T=a(22,k);td=mod(a(14:2:20,k),T);lo=mod(a(15:2:21,k),T);
        knots=unique([0;td;lo;T]);mid=(knots(1:end-1)+knots(2:end))/2;
        modes=mod(mid-td.',T)<mod(lo-td,T).';f=~any(modes,2);
        if all(f),counts(k)=1;else,counts(k)=sum(f&~circshift(f,1));end
        % Legacy order is BL,FL,BR,FR; geometry uses native BL,BR,FL,FR.
        phi=a(4,k);alpha=a([6 10 8 12],k);
        clearance=a(2,k)+e.s(:)*sin(phi)-e.l_0(:).*cos(phi+alpha);
        minimum(k)=min(clearance);
        if all(alpha(1:2)>0)&&all(alpha(3:4)<0),posture(k)="G";
        elseif all(alpha(1:2)<0)&&all(alpha(3:4)>0),posture(k)="E";else,posture(k)="M";end
    end
    [lo,imin]=min(a(1,:));[hi,imax]=max(a(1,:));
    record=struct('source',file,'sha256',before,'matrix_size',size(a),'target_apex_velocity_interval',[lo hi], ...
        'velocity_extremum_columns',[imin imax],'final_apex_velocity',a(1,end), ...
        'flight_counts',counts,'one_flight_runs',runs(counts==1),'two_flight_runs',runs(counts==2), ...
        'initial_minimum_swing_clearance',minimum,'initial_nonpenetrating_count',sum(minimum>=-1e-8), ...
        'maximum_speed_initial_penetration',max(0,-minimum(imax)), ...
        'initial_postures',posture,'initial_pitch_rates',a(5,:), ...
        'target_levels',linspace(lo,hi,20),'target_speed_tolerance',1e-6,'maximum_qualified_sample_velocity_gap',(hi-lo)/19, ...
        'correspondence','unresolved: physical component, posture, flight count and legacy filename remain separate');
    assert(strcmp(before,RoundSHA256_v3(file)),'AuditLegacyBounding:Changed','Protected source changed.');
    audit.families.(name)=record;first{n}=a(:,1);
end
audit.first_columns_exactly_equal=isequal(first{1},first{2});
audit.first_column_posture=audit.families.BG.initial_postures(1);
audit.first_column_pitch_rate=first{1}(5);
end
function out=runs(mask)
d=diff([false mask false]);out=[find(d==1).' find(d==-1).'-1];
end
