function output=PlotEssentialBranchDiagnostics_v3(file,options)
%PLOTESSENTIALBRANCHDIAGNOSTICS_V3 Saved observables and earned graph edges.
% No integration, new admission or automatic replay. Thin native carriers do
% not contain full physical event sides. Optional saved contact observations
% must be keyed by this exact dataset SHA, point index and native identity.
if nargin<2,options=struct();end
o=struct('RunContext',[],'Indices',[],'XAxis','section_velocity','Visible','off','OutputBase','','ObservationFile','');
for key=fieldnames(options).'
 assert(isfield(o,key{1}),'BranchPlot:Option','Unknown option %s.',key{1});o.(key{1})=options.(key{1});
end
assert(ismember(o.XAxis,{'section_velocity','bounding_amplitude','energy'}),'BranchPlot:XAxis','Unknown abscissa.');
if ~isempty(o.RunContext),assert(isa(o.RunContext,'NumericalRunContext_v3'));o.RunContext.check();end
source=identity(file);ix=EssentialBranchSolutionFile_v3.index(file);indices=o.Indices(:);
observationSource=struct();evidence=cell(numel(ix.points),1);
if ~isempty(o.ObservationFile)
 observationSource=identity(o.ObservationFile);z=load(o.ObservationFile,'observations');observations=z.observations;
 assert(strcmp(observations.schema,'point-keyed-saved-contact-observations-v1')&&strcmp(observations.dataset_sha256,source.sha256),'BranchPlot:ObservationDataset','Contact observations must bind the exact saved dataset.');
 for k=1:numel(observations.rows)
  row=observations.rows{k};index=row.source_dataset_index;assert(isscalar(index)&&index==fix(index)&&index>=1&&index<=numel(ix.points)&&isempty(evidence{index}),'BranchPlot:ObservationIndex','Contact observation keys must be unique dataset indices.');
  assert(strcmp(row.native_id,ix.points{index}.native_id)&&strcmp(row.audit.schema,'physical-touchdown-viability-audit-v1'),'BranchPlot:ObservationIdentity','Contact observations do not belong to this native point.');evidence{index}=row;
 end
end
if isempty(indices),indices=(1:numel(ix.points)).';end
assert(all(isfinite(indices)&indices==fix(indices)&indices>=1&indices<=numel(ix.points))&&numel(unique(indices))==numel(indices),'BranchPlot:Indices','Select distinct saved indices.');
n=numel(indices);assert(n>0,'BranchPlot:Empty','No saved points were selected.');s=QuadrupedSchema_v3.shared();values=nan(n,8);labels=cell(n,1);ids=labels;components=labels;contacts=cell(n,1);phaseQualified=false(n,1);qualified=false(n,1);
for first=1:16:n
 check(o.RunContext);batch=first:min(first+15,n);[orbits,reports,metadata]=EssentialBranchSolutionFile_v3.loadSolutions(file,indices(batch));
 for j=1:numel(batch)
  k=batch(j);orbit=orbits{j};report=reports{j};m=metadata{j};check(o.RunContext);
  ids{k}=OrbitContentIdentity_v3(orbit);components{k}=char(m.component_identity);labels{k}=char(m.classification);
  qualified(k)=report.accepted&&numel(fieldnames(report.acceptance_gates))==9&&all(structfun(@logical,report.acceptance_gates));
  assert(qualified(k),'BranchPlot:Admission','A selected point lacks the stored nine-gate admission.');
  assert(isfield(report,'primitive')&&report.acceptance_gates.primitive_identity&&strcmp(char(report.primitive.status),'primitive_within_checked_bound')&&report.primitive.cover_count==1&&isfinite(report.primitive.primitive_period)&&abs(report.primitive.primitive_period-orbit.period)<=1e-8*max(1,orbit.period),'BranchPlot:Primitive','A stored primitive-period observation is required.');
  speed=OrbitSpeed_v3(orbit,report.primitive.primitive_period);x=orbit.initial_state(:);
  phaseQualified(k)=~any(orbit.initial_mode)&&abs(x(s.State.dy))<=1e-8&&report.classification.flight_count_certain&&report.classification.primitive_flight_count==1;
  A=mean(x(s.Leg.AngleIndices(1:2)))-mean(x(s.Leg.AngleIndices(3:4)));
  assert(isscalar(m.nativeE)&&isfinite(m.nativeE)&&isscalar(m.signedmeanU)&&isfinite(m.signedmeanU));
  assert(abs(speed.mean_signed_velocity-m.signedmeanU)<=1e-10*max(1,abs(m.signedmeanU)),'BranchPlot:MeanSpeed','Stored scalar drift and metadata disagree.');
  margin=NaN;incoming=NaN;entry=evidence{indices(k)};
  if isempty(entry)
   contacts{k}=struct('status','unavailable_in_thin_carrier','reason','No separately source-bound saved physical-contact observation was supplied.');
  else
   contacts{k}=entry;a=entry.audit;
   if a.inspection_complete&&isempty(a.inspection_failures)&&~isempty(a.records)&&all(cellfun(@(v)v.surface_localized&&v.reset_consistent&&v.downward_chart&&strcmp(v.status,'compressive_post_reset_direction')&&v.incoming_guard_slope<0,a.records))
    margin=min(cellfun(@(v)-v.post_reset_radial_rate,a.records));incoming=min(cellfun(@(v)-v.incoming_guard_slope,a.records));
   end
  end
  % NaN preserves unresolved/equality/localization states; zero guard value
  % at an expected event is never used as a vanishing viability margin.
  values(k,:)=[x(s.State.dx),speed.mean_signed_velocity,m.nativeE,A,orbit.period,margin,incoming,report.full_closure];
 end
end
map=zeros(numel(ix.points),1);map(indices)=1:n;edges=zeros(0,2);
for k=1:numel(ix.edges),e=ix.edges{k};if map(e.from)>0&&map(e.to)>0,edges(end+1,:)=[map(e.from),map(e.to)];end,end %#ok<AGROW>
data=struct('schema','saved-essential-branch-diagnostics-v1','source',source,'source_indices',indices,'native_ids',{ids},'native_labels',{labels},'component_ids',{components}, ...
 'columns',{{'section_horizontal_velocity','signed_mean_velocity','mechanical_energy','initial_hind_minus_fore_angle','primitive_period','minimum_compressive_TD_radial_margin','minimum_incoming_TD_slope_magnitude','full_nongauge_closure'}}, ...
 'values',values,'ordinary_edges',edges,'one_flight_all_swing_apex_phase_verified',phaseQualified,'stored_nine_gates_passed',qualified,'saved_contact_observations',{contacts},'contact_observation_source',observationSource, ...
 'new_admissions',0,'new_ODE_integrations',0,'new_Poincare_entries',0,'new_native_flow_calls',0, ...
 'scope','Numerical saved-point observations. Lines use only explicit earned edges and do not prove continuum-wide validity. Typed links are not ordinary edges. Initial hind-minus-fore angle is signed body-relative amplitude at the saved phase. No historical-family phase correspondence or target coverage is inferred. Contact margins require separately saved, point-keyed physical-contact facts; unavailable or unresolved values stay NaN. No dynamics or trajectory replay is performed.');
if strcmp(o.XAxis,'section_velocity'),abscissa=values(:,1);xLabel='Saved section horizontal velocity';if all(phaseQualified),xLabel='Native one-flight apex horizontal velocity';end
elseif strcmp(o.XAxis,'bounding_amplitude'),abscissa=values(:,4);xLabel='Initial hind minus fore angle, A (rad)';else,abscissa=values(:,3);xLabel='Mechanical energy E';end
fig=figure('Visible',o.Visible,'Color','w','Position',[30 30 1370 900]);layout=tiledlayout(fig,2,3,'TileSpacing','compact','Padding','loose');
columns=[3 4 5 2 6 7];ylabs={'Mechanical energy E','Initial hind minus fore angle, A (rad)','Primitive period T','Signed mean velocity, Delta x / T','Minimum -Ldot+ over actual TD','Minimum incoming -gdot- over actual TD'};
groups=unique(labels,'stable');colors=lines(max(1,numel(groups)));
for panel=1:6
 ax=nexttile(layout);hold(ax,'on');y=values(:,columns(panel));
 for k=1:size(edges,1),ij=edges(k,:);plot(ax,abscissa(ij),y(ij),'-','Color',[.65 .65 .65],'LineWidth',.8,'HandleVisibility','off');end
 for group=1:numel(groups),mask=strcmp(labels,groups{group});scatter(ax,abscissa(mask),y(mask),22,colors(group,:),'filled','DisplayName',groups{group});end
 xlabel(ax,xLabel);ylabel(ax,ylabs{panel});grid(ax,'on');box(ax,'on');if panel==1,legend(ax,'Location','best');end
 if panel>=5,yline(ax,0,':','HandleVisibility','off');end
end
title(layout,sprintf('%d saved admitted points, %d explicit ordinary edges',n,size(edges,1)));subtitle(layout,sprintf('Finite numerical observations; contact margins available for %d/%d points. Typed links omitted.',sum(isfinite(values(:,6))),n));
output=struct('figure',fig,'data',data,'exports',struct());
if ~isempty(o.OutputBase)
 parent=fileparts(o.OutputBase);assert(isfolder(parent),'BranchPlot:OutputFolder','The output directory must already exist.');
 paths={[o.OutputBase '.png'],[o.OutputBase '_data.mat']};assert(~any(cellfun(@isfile,paths)),'BranchPlot:ExistingOutput','Never replace an existing scientific export.');
 exportgraphics(fig,paths{1},'Resolution',240);save(paths{2},'data','-v7');
 a=load(paths{2},'data');b=load(paths{2},'data');assert(strcmp(C1ScientificDigest_v3(a.data),C1ScientificDigest_v3(data))&&strcmp(C1ScientificDigest_v3(b.data),C1ScientificDigest_v3(data)));
 output.exports=struct('PNG',identity(paths{1}),'data',identity(paths{2}));
end
check(o.RunContext);assert(strcmp(RoundSHA256_v3(file),source.sha256),'BranchPlot:SourceChanged','The saved source changed during plotting.');
if ~isempty(o.ObservationFile),assert(strcmp(RoundSHA256_v3(o.ObservationFile),observationSource.sha256),'BranchPlot:ObservationChanged','The saved contact evidence changed during plotting.');end
end
function check(c),if ~isempty(c),c.check();end,end
function v=identity(f),d=dir(f);assert(isscalar(d)&&~d.isdir);v=struct('file',char(java.io.File(f).getCanonicalPath()),'sha256',RoundSHA256_v3(f),'bytes',d.bytes);end
