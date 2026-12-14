function seqrun()
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
s = load([L 'Tolt_10_20_2.mat']); R = s.results; n = size(R, 2);
lab = strings(1, n); seq = strings(1, n); q = NaN(1, n); v = NaN(1, n); dB = v; dF = v;
for c = 1:n
    [~, a, ~, ~, in] = Gait_Identification(R(:, c));
    lab(c) = a; seq(c) = string(in.footfallSequence); q(c) = in.lateralPhase; v(c) = in.meanSpeed; dB(c) = in.duty(1); dF(c) = in.duty(2);
end
key = lab + " " + seq; j = 1;
while j <= n
    e = j; while e < n && key(e+1) == key(j), e = e + 1; end
    fprintf('cols %d-%d %s | speed %.3f..%.3f | q %.3f..%.3f | dB %.3f..%.3f | dF %.3f..%.3f\n', j, e, key(j), v(j), v(e), min(q(j:e)), max(q(j:e)), min(dB(j:e)), max(dB(j:e)), min(dF(j:e)), max(dF(j:e)));
    j = e + 1;
end
f = dir([L '**/*.mat']); cnt = containers.Map();
for k = 1:numel(f)
    S = load(fullfile(f(k).folder, f(k).name)); if ~isfield(S, 'results'), continue; end
    R = S.results; ss = strings(1, size(R, 2));
    for c = 1:size(R, 2), [~, ~, ~, ~, in] = Gait_Identification(R(:, c)); if strcmp(in.pattern, 'TL'), ss(c) = string(in.footfallSequence); else, ss(c) = "-"; end, end
    u = unique(ss(ss ~= "-")); if isempty(u), continue; end
    tag = strjoin(u, '+'); if isKey(cnt, tag), cnt(tag) = cnt(tag) + 1; else, cnt(tag) = 1; end
end
ks = keys(cnt); for k = 1:numel(ks), fprintf('legacy branches with TL columns of sequence %s: %d\n', ks{k}, cnt(ks{k})); end
end
