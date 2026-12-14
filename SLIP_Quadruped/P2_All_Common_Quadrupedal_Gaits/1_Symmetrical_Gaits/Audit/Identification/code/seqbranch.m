function seqbranch()
% Branches of Legacy_S1 whose TL columns hold one footfall sequence only: where they start and end.
L = 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1/';
f = dir([L '**/*.mat']);
for k = 1:numel(f)
    S = load(fullfile(f(k).folder, f(k).name)); if ~isfield(S, 'results'), continue; end
    R = S.results; n = size(R, 2); seq = strings(1, n); pat = strings(1, n); q = NaN(1, n); v = q; dB = q; dF = q;
    for c = 1:n
        [~, ~, ~, ~, in] = Gait_Identification(R(:, c));
        pat(c) = in.pattern; seq(c) = string(in.footfallSequence); q(c) = in.lateralPhase; v(c) = in.meanSpeed; dB(c) = in.duty(1); dF(c) = in.duty(2);
    end
    tl = pat == "TL"; if ~any(tl), continue; end
    u = unique(seq(tl & seq ~= ""));
    if numel(u) ~= 1, continue; end
    rel = erase(fullfile(f(k).folder, f(k).name), [pwd '/' L]);
    fprintf('%s: %s only, %d columns (%d TL) | speed %.3f..%.3f | q %.3f..%.3f | max|dB-dF| %.1e | P(J,ll,kl,ks) %g %g %g %g\n', rel, u, n, nnz(tl), min(v), max(v), min(q(tl)), max(q(tl)), max(abs(dB - dF)), R(25,1), R(26,1), R(23,1), R(24,1));
    fprintf('   q at the ends: %.4f (speed %.3f) and %.4f (speed %.3f)\n', q(1), v(1), q(end), v(end));
end
end
