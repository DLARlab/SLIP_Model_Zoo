function tlipcheck()
f = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/10_20_1_ll0p8/';
raw = load([f '_logs/TLIP_10_20_1_ll0p8_raw.mat']);
disp(fieldnames(raw));
si = raw.seed_info; disp(si.seed_description);
src = si.source_end(:,1); X1 = si.X1(:); X2 = si.X2(:);
fprintf('src vs X1 rows 1:22 diff norm %.4g\n', norm(src(1:22)-X1(1:22)));
disp(table((1:22)', src(1:22), X1(1:22), 'VariableNames', {'row','src','X1'}));
R = raw.results; fprintf('raw columns %d\n', size(R,2));
d = vecnorm(R(1:22,:) - src(1:22)); [m,j] = min(d); fprintf('min raw distance to src %.4g at column %d\n', m, j);
d1 = vecnorm(R(1:22,:) - X1(1:22)); [m1,j1] = min(d1); fprintf('min raw distance to X1 %.4g at column %d\n', m1, j1);
b = load([f 'S0/TLIP_10_20_1_ll0p8.mat']); 
disp(fieldnames(b)); 
end
