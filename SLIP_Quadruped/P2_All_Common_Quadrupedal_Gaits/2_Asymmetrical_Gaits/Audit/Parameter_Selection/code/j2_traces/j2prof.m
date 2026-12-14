function j2prof()
% After the last split crossing, does each trace follow BG2 or a mirror arc?
N = '/private/tmp/claude-501/s/958974890817/scratchpad/';
G = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits/';
P = [10;20;2;1;0;0.5;1];
b = load([N 'j2/bg2_down.mat']); o = load([G 'C2/C2_BG2_10_20_2.mat']);
BG = [b.res(1:22,:), o.results(1:22,:)]; sb = OrbitSignature([BG; repmat(P,1,size(BG,2))]);
for c = {'HG2_L',1; 'HG2_L',2; 'FG2',1; 'FG2',2}.'
    s = load(sprintf('%sj2/trace_%s_%d.mat', N, c{1}, c{2})); r = [s.res(1:22,:); repmat(P,1,size(s.res,2))];
    a = ContactAdmissibility(r); m = Measures(r); sr = OrbitSignature(r);
    d = arrayfun(@(k) min(vecnorm(sb - sr(:,k))), 1:size(r,2));
    fprintf('== %s dir %d (%d cols)\n', c{1}, c{2}, size(r,2));
    for k = unique([1:15:size(r,2), size(r,2)])
        fprintf('  col %4d speed %7.4f E %.4f hind %8.1e fore %8.1e gap %8.1e distBG2 %.3g push %d\n', k, a.meanSpeed(k), a.energy(k), m.hindSplit(k), m.foreSplit(k), m.gap(k), d(k), a.push(k));
    end
end
end
function m = Measures(results)
period = results(22, :); timing = mod(results(14:21, :), period);
mid = @(leg) timing(2*leg-1, :) + mod(timing(2*leg, :) - timing(2*leg-1, :), period)/2;
w = @(p) p - round(p);
hind = exp(2i*pi*mid(1)./period) + exp(2i*pi*mid(3)./period); fore = exp(2i*pi*mid(2)./period) + exp(2i*pi*mid(4)./period);
m = struct('gap', angle(fore./hind)/(2*pi), 'hindSplit', w((mid(3) - mid(1))./period), 'foreSplit', w((mid(4) - mid(2))./period));
end
