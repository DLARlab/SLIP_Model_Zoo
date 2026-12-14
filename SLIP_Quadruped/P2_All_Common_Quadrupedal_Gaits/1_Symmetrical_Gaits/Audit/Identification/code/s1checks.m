function s1checks()
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
pc = load([L 'Pace_10_20_2.mat']); PC = pc.results;
tr = load([L 'Trot_10_20_2.mat']); TR = tr.results;
tl = load([L 'Tolt_10_20_2.mat']); TL = tl.results;
%% 1. pace with fore legs exchanged vs trot
SW = SwapFore(PC);
d = NaN(1, size(SW,2));
for c = 1:size(SW,2)
    d(c) = min(StateDistance(SW(:,c), TR));
end
fprintf('pace->sF vs trot: nearest-column distance median %.3g max %.3g (cols %d vs %d)\n', median(d), max(d), size(PC,2), size(TR,2));
fprintf('  labels of swapped pace: %s\n', strjoin(unique(arrayfun(@(c) string(Gait_Identification(SW(:,c))), 1:size(SW,2))), ' '));
r = arrayfun(@(c) norm(Quadrupedal_ZeroFun_v2(SW(1:22,c).', SW(23:29,c).', 'skipSolve'), inf), 1:20:size(SW,2));
fprintf('  residual of swapped pace columns: max %.3g\n', max(r));
%% 2. labels at every apex
for B = {PC, TR, TL; 'PC', 'TR', 'TL'}
    R = B{1}; name = B{2}; cols = unique(round(linspace(1, size(R,2), 40)));
    nApex = []; mism = 0; tested = 0;
    for c = cols
        [~, a0] = Gait_Identification(R(:,c));
        try
            apex = ApexStructure(R(1:22,c), R(23:29,c));
        catch
            continue;
        end
        nApex(end+1) = numel(apex); %#ok<AGROW>
        for k = 1:numel(apex)
            Z = EventTimingRegulation(apex(k).Z);
            [~, ak] = Gait_Identification([Z; R(23:29,c)]);
            tested = tested + 1;
            if ak ~= a0, mism = mism + 1; fprintf('  %s col %d apex %d: %s vs stored %s\n', name, c, k, ak, a0); end
        end
    end
    fprintf('%s: %d columns, apexes per stride %s, %d re-anchored labels, %d differ\n', name, numel(cols), mat2str(unique(nApex)), tested, mism);
end
%% 3. odd single columns
odd = {'Pace/kl/BD1_11_20_2_PC.mat', 'Trot/BD1_10_25_2_TR.mat', 'Tolt/kl/BD1_12_20_2_TL.mat', 'Tolt/ll/BD1_10_20_2_TL_0.6.mat'};
for o = odd
    s = load([L o{1}]); R = s.results; labs = arrayfun(@(c) string(Gait_Identification(R(:,c))), 1:size(R,2));
    [u, ~, w] = unique(labs); cnt = accumarray(w(:),1); [~, m] = min(cnt); k = find(w == m);
    for c = k(:).'
        X = R(:,c); T = X(22); t = mod(X(14:21), T); ph = @(a,b) min(mod(a-b,T), T-mod(a-b,T))/T;
        fprintf('%s col %d/%d label %s (others %s): |BL-FL| td %.2g lo %.2g, |BL-FR| td %.2g lo %.2g, half defect %.2g, speed col\n', o{1}, c, size(R,2), labs(c), strjoin(u, '/'), ...
            ph(t(1),t(3)), ph(t(2),t(4)), ph(t(1),t(7)), ph(t(2),t(8)), max(abs([ph(t(1),t(5)) ph(t(3),t(7))]-0.5)));
        if c > 1, fprintf('    neighbours: %s %s\n', labs(c-1), labs(min(c+1,end))); end
    end
end
%% 4. tolt pair phase along the branch (fore minus hind midstance, circular)
p = PairPhase(TL); fprintf('TL pair phase (FL-BL midstance, in (-0.5,0.5]): first %.4f last %.4f min %.4f max %.4f\n', p(1), p(end), min(p), max(p));
labs = arrayfun(@(c) string(Gait_Identification(TL(:,c))), 1:size(TL,2));
for u = unique(labs), q = p(labs == u); fprintf('   %s: phase %.4f..%.4f (%d cols)\n', u, min(q), max(q), numel(q)); end
ends = TL(:, [1 end]); for e = 1:2, [~, a] = Gait_Identification(ends(:,e)); fprintf('   end %d label %s, nearest pace column distance %.3g, nearest trot %.3g\n', e, a, min(StateDistance(ends(:,e), PC)), min(StateDistance(ends(:,e), TR))); end
end
function R = SwapFore(R)
R([8 9 12 13], :) = R([12 13 8 9], :);
R([16 17 20 21], :) = R([20 21 16 17], :);
end
function d = StateDistance(x, R)
T = R(22,:); e = mod(R(14:21,:) - mod(x(14:21), x(22)), T); e = min(e, T - e);
d = sqrt(sum((R(1:13,:) - x(1:13)).^2, 1) + sum(e.^2, 1) + (R(22,:) - x(22)).^2 + sum((R(23:29,:) - x(23:29)).^2, 1));
end
function p = PairPhase(R)
T = R(22,:); t = mod(R(14:21,:), T);
mid = @(td, lo) mod(td + mod(lo - td, T)/2, T);
p = mod(mid(t(3,:), t(4,:)) - mid(t(1,:), t(2,:)), T)./T; p(p > 0.5) = p(p > 0.5) - 1;
end
