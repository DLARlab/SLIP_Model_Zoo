function e2fg2h()
% e2fg2h: length of the stored FG2_H daughter at the four sets: columns to speed 9, end speed, fore split.
root = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
sets = {'10_20_0p85_ll0p65','10_20_0p85_ll0p7','10_20_1_ll0p8','10_20_2'};
for i = 1:numel(sets)
    s = load(fullfile(root, sets{i}, 'C2', ['C2_FG2_H_' sets{i} '.mat']), 'results'); R = s.results;
    a = ContactAdmissibility(R); v = a.meanSpeed;
    P = R(22,:); t = mod(R(14:21,:), P); mid = @(l) t(2*l-1,:) + mod(t(2*l,:)-t(2*l-1,:), P)/2;
    fs = mid(4)-mid(2); fs = fs./P; fs = fs - round(fs);
    k9 = find(v > 9, 1);
    step = vecnorm(diff(R(1:13,:),1,2));
    fprintf('%s: %d columns, speed %.3f -> %.3f (min %.3f max %.3f), first >9 at col %s, |foreSplit| max %.4f end %.3g, median step %.4f\n', ...
        sets{i}, size(R,2), v(1), v(end), min(v), max(v), mat2str(k9), max(abs(fs)), fs(end), median(step));
end
s = load(fullfile(root, '10_20_1_ll0p8', 'C2', '_Floquet', 'C2_BG2_10_20_1_ll0p8_switching.mat'));
sw = s.switching; for k = 1:numel(sw), fprintf('switch %d: key %s radius %.3f rays %d sym %s\n', k, char(string(sw(k).key)), sw(k).radius, size(sw(k).X1,2), strjoin(string({sw(k).info.rays.symmetry}), ' | ')); end
end
