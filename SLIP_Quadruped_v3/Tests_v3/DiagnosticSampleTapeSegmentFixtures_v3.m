function cases=DiagnosticSampleTapeSegmentFixtures_v3()
% Analytic saved-value fixtures shared as inputs, never expected cores.
cases={};
x=base(5);cases{end+1}=entry('uniform_linear',x,[1 5],1,false,struct());
x=base(6);for k=4:6,x(k).source='b';end
cases{end+1}=entry('source_char_layout',x,[1 3;4 6],2,false,struct());
x=base(8);for k=5:8,x(k).physical_admissibility.reasons={'a','bb'};x(k).physical_admissibility.invalid_legs=[1;2];end
cases{end+1}=entry('auxiliary_cell_and_double_shapes',x,[1 4;5 8],1,true,struct());
x=base(9);for k=4:6,x(k).physical_admissibility.reasons={'x'};end
cases{end+1}=entry('returning_layout',x,[1 3;4 6;7 9],1,true,struct());
x=hidden(false);cases{end+1}=entry('cross_boundary_TD_minimum',x,[1 2;3 4],1,true, ...
 struct('minimum_value',-.25,'minimum_left',2,'minimum_right',3,'minimum_count',1));
x=hidden(true);cases{end+1}=entry('cross_boundary_TD_and_LO_minima',x,[1 2;3 4],1,true, ...
 struct('minimum_value',-.25,'minimum_left',2,'minimum_right',3,'minimum_count',2));
x=base(8);start=bitshift(uint64(1),53);values=start+uint64([6 4 8 5 10 3 7 9]);
for k=1:8,x(k).physical_admissibility.counter=values(k);if k>4,x(k).physical_admissibility.reasons={'a'};end,end
cases{end+1}=entry('native_uint64_extrema',x,[1 4;5 8],1,true, ...
 struct('uint64_min',start+uint64(3),'uint64_max',start+uint64(10),'min_index',6,'max_index',5));
x=base(8);values=[1 NaN NaN NaN NaN Inf Inf 2];
for k=1:8,x(k).energy=values(k);if k>4,x(k).physical_admissibility.reasons={'a'};end,end
cases{end+1}=entry('nonfinite_run_crosses_schema_boundary',x,[1 4;5 8],1,true,struct('nonfinite_counts',[4 2 0],'nonfinite_runs',[1 1 0]));
x=base(8);negativeZero=typecast(bitshift(uint64(1),63),'double');for k=5:8,x(k).mode=negativeZero;end
cases{end+1}=entry('signed_zero_typed_groups',x,[1 8],2,false,struct());
x=base(6);x(4).time=x(3).time;for k=4:6,x(k).physical_admissibility.reasons={'a'};end
cases{end+1}=entry('nonincreasing_boundary_time',x,[1 3;4 6],1,true,struct('boundary_time_frontiers',1));
x=base(7);x(4).physical_admissibility.reasons={'a'};
cases{end+1}=entry('singleton_middle_segment',x,[1 3;4 4;5 7],1,true,struct());
x=base(6);x(1).guard_values=5e-14;x(4).guard_values=0;
for k=4:6,x(k).physical_admissibility.reasons={'a'};end
cases{end+1}=entry('rounding_envelope_earliest_overlap',x,[1 3;4 6],1,true,struct('envelope_earliest_left',1));
end
function x=base(n)
value=struct('time',0,'source','first','state',[0;1],'mode',0,'guard_values',1, ...
 'guard_directions',-1,'guard_derivatives',0,'guard_enabled',true, ...
 'physical_admissibility',struct('reasons',{cell(0,1)},'invalid_legs',zeros(0,1)), ...
 'axial_forces',1,'energy',1,'diagnostic_error','');
x=repmat(value,n,1);for k=1:n,x(k).time=double(k-1);x(k).state=[double(k);1];end
end
function x=hidden(twoGuards)
x=base(4);for k=3:4,x(k).physical_admissibility.reasons={'a'};end
x(2).guard_derivatives=-5;x(3).guard_derivatives=5;
if twoGuards
 for k=1:4
  d=x(k).guard_derivatives;x(k).guard_values=[1;-1];x(k).guard_derivatives=[d;-d];
  x(k).guard_directions=[-1;1];x(k).guard_enabled=[true;true];
 end
end
end
function c=entry(name,samples,ranges,groups,boundary,known)
c=struct('name',name,'samples',samples,'known_maximal_ranges',ranges,'known_global_group_count',groups, ...
 'same_group_schema_boundary_expected',boundary,'analytic_known_values',known);
end
