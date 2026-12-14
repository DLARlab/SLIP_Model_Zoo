function tsecB(cases, secs)
%TSECB Section Floquet at event sections vs the stored apex multipliers.
%   CASES: rows {file, columns}. SECS: section labels to test.
A = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
for c = 1:size(cases, 1)
    file = cases{c, 1}; cols = cases{c, 2};
    L = load(fullfile(A, file), 'results'); R = L.results(:, cols);
    [fd, nm] = fileparts(file);
    F = load(fullfile(A, fd, '_Floquet', [nm '_floquet.mat']), 'floquet_results'); F = F.floquet_results;
    for s = 1:numel(secs)
        sec = PoincareSection(secs{s});
        [Rs, is] = PoincareSectionShift(R, sec);
        fprintf('\n===== %s | %s\n', nm, sec.Label);
        for j = 1:numel(cols)
            k = find(F.indices == cols(j), 1); la = []; why = '';
            if ~isempty(k)
                if F.accepted(k), la = F.multipliers(:, k); else, why = char(strjoin(string(F.reasons{k}), ' | ')); end
            end
            t0 = tic;
            [~, lam, ~, info] = SectionFloquet_Quadruped_v2(Rs(1:22, j), Rs(23:29, j), sec);
            dist = NaN; if ~isempty(lam) && ~isempty(la), dist = SetDistance(lam, la); end
            fprintf('col %5d | %-8s res %.0e | rate %+.3g gap %.1e tied %d | %s gap %.1e conv %.1e | max|lam| %7.4f vs apex %7.4f | dist %.1e | %.1fs\n', ...
                cols(j), is(j).status, is(j).residual_after, info.rate, is(j).event_gap, nnz(is(j).tied), info.status, ...
                info.rank_gap, info.convergence, MaxAbs(lam), MaxAbs(la), dist, toc(t0));
            if ~info.accepted, fprintf('      reasons: %s\n', strjoin(info.reasons, ' | ')); end
            if isempty(la) && ~isempty(why), fprintf('      apex rejected: %s\n', why); end
        end
    end
end
end
function m = MaxAbs(l), if isempty(l), m = NaN; else, m = max(abs(l)); end, end
function d = SetDistance(a, b)
a = a(:); b = b(:); d = 0;
for i = 1:numel(a)
    [m, k] = min(abs(b - a(i))); d = max(d, m/max(1, abs(a(i)))); b(k) = Inf;
end
end
