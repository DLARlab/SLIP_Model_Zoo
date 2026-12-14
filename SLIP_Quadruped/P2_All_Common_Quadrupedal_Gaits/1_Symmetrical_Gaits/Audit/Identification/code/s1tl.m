function s1tl()
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
s = load([L 'Tolt_10_20_2.mat']); R = s.results; a = ContactAdmissibility(R);
labs = arrayfun(@(c) string(Gait_Identification(R(:,c))), 1:size(R,2));
T = R(22,:); t = mod(R(14:21,:), T); mid = @(td, lo) mod(td + mod(lo - td, T)/2, T);
p = mod(mid(t(3,:), t(4,:)) - mid(t(1,:), t(2,:)) + T/2, T)./T - 0.5;
k = find(p(1:end-1).*p(2:end) < 0 & abs(p(1:end-1)) < 0.1);
fprintf('Tolt_10_20_2: phase crosses 0 between columns %s at speed %s\n', mat2str(k), mat2str(round(a.meanSpeed(k), 4)));
% run-length of labels with speed ranges
j = 1;
while j <= numel(labs)
    e = j; while e < numel(labs) && labs(e+1) == labs(j), e = e + 1; end
    fprintf('  cols %d-%d %s speed %.3f..%.3f phase %.3f..%.3f duty(BL) %.3f..%.3f\n', j, e, labs(j), a.meanSpeed(j), a.meanSpeed(e), min(p(j:e)), max(p(j:e)), min(mod(t(2,j:e)-t(1,j:e), T(j:e))./T(j:e)), max(mod(t(2,j:e)-t(1,j:e), T(j:e))./T(j:e)));
    j = e + 1;
end
% are stored event times wrapped into [0, T)?
f = [dir([L '**/*.mat']); dir('P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/10_20_*/C*/*.mat')];
bad = 0; tot = 0;
for q = f.'
    S = load(fullfile(q.folder, q.name)); if ~isfield(S, 'results'), continue; end
    E = S.results(14:21,:); TT = S.results(22,:); tot = tot + numel(E);
    bad = bad + nnz(E < 0 | E >= TT);
end
fprintf('event times outside [0,T): %d of %d (legacy symmetric and asymmetric C0/C1/C2 files)\n', bad, tot);
% BranchNameParts on symmetric names
for n = ["PC_10_20_2.mat", "TR-W_10_20_0p85_ll0p7.mat", "TL-A_10_20_2.mat", "PCIP_10_20_2.mat", "TRIP-W_10_20_2.mat"]
    try
        pp = BranchNameParts(n); fprintf('BranchNameParts(%s): %s\n', n, jsonencode(pp));
    catch ME
        fprintf('BranchNameParts(%s): error %s\n', n, ME.message);
    end
end
end
