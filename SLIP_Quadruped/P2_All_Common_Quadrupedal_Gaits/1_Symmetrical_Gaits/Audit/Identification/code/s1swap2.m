function s1swap2()
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
pc = load([L 'Pace_10_20_2.mat']); PC = pc.results; tr = load([L 'Trot_10_20_2.mat']); TR = tr.results;
SB = PC; SB([6 7 10 11], :) = PC([10 11 6 7], :); SB([14 15 18 19], :) = PC([18 19 14 15], :);
% distance from each relabelled pace column to the trot polyline (segments between columns)
d = NaN(1, size(SB,2)); step = vecnorm(diff(TR(1:22,:), 1, 2));
for c = 1:size(SB,2)
    x = SB(1:22, c); best = inf;
    for k = 1:size(TR,2)-1
        a = TR(1:22,k); b = TR(1:22,k+1); u = b - a; s = max(0, min(1, (x - a).'*u/(u.'*u)));
        best = min(best, norm(x - a - s*u));
    end
    d(c) = best;
end
fprintf('hind-swapped pace to trot polyline: median %.3g, 95%% %.3g, max %.3g; trot column spacing median %.3g\n', median(d), prctile(d, 95), max(d), median(step));
[~, w] = max(d); fprintf('  worst pace column %d (speed %.4f)\n', w, ContactAdmissibility(PC(:,w)).meanSpeed);
% in-place: the walking pace near zero speed
a = ContactAdmissibility(PC); [~, z] = min(abs(a.meanSpeed));
fprintf('pace: speed changes sign between columns %s; smallest |speed| %.3g at col %d, label %s\n', mat2str(find(a.meanSpeed(1:end-1).*a.meanSpeed(2:end) < 0)), abs(a.meanSpeed(z)), z, Gait_Identification(PC(:,z)));
fprintf('pace first 5 columns speed %s labels %s\n', mat2str(a.meanSpeed(1:5), 3), strjoin(arrayfun(@(c) string(Gait_Identification(PC(:,c))), 1:5), ' '));
b = ContactAdmissibility(TR); fprintf('trot first 5 speeds %s\n', mat2str(b.meanSpeed(1:5), 3));
end
