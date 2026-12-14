function tlipcheck2()
f = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_1_ll0p8/';
raw = load([f '_logs/TLIP_10_20_1_ll0p8_raw.mat']);
si = raw.seed_info; X1 = si.X1(:); R = raw.results;
disp(table((1:22)', X1(1:22), R(1:22,1), R(1:22,2), R(1:22,end), 'VariableNames', {'row','X1','raw1','raw2','rawEnd'}));
T = R(22,:); duty = @(C) mod(C([15 17 19 21],:) - C([14 16 18 20],:), C(22,:))./C(22,:);
fprintf('X1 duties %s\n', mat2str(duty(X1)',4));
fprintf('raw1 duties %s\n', mat2str(duty(R(:,1))',4));
b = load([f 'S0/TLIP_10_20_1_ll0p8.mat']);
disp(b.zero_speed_end); disp(b.seed_description);
B = b.results; fprintf('stored first col energy? T %.4f, last T %.4f\n', B(22,1), B(22,end));
disp(table((1:22)', B(1:22,1), B(1:22,end), 'VariableNames', {'row','first','last'}));
fprintf('stored duties first %s last %s\n', mat2str(duty(B(:,1))',4), mat2str(duty(B(:,end))',4));
fprintf('min distance stored to X1: %.4g\n', min(vecnorm(B(1:22,:)-X1(1:22))));
end
