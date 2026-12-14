function ipcount(beforeFile)
load(beforeFile, 'L');
asym = contains({L.file}, '2_Asymmetrical_Gaits');
nSymInAsym = sum(arrayfun(@(e) nnz(e.symmetric), L(asym)));
fprintf('asymmetrical files %d, columns %d, symmetrical columns there %d\n', nnz(asym), sum(arrayfun(@(e) numel(e.abbr), L(asym))), nSymInAsym);
if nSymInAsym > 0
    for e = L(asym)
        if any(e.symmetric), fprintf('  %s: %s\n', e.file, strjoin(unique(e.abbr(e.symmetric)), ' ')); end
    end
end
nIP = 0; vmin = inf; ncol = 0;
for e = L(~asym)
    R = load(e.file, 'results'); R = R.results;
    for c = 1:size(R, 2)
        [~, a, ~, ~, in] = Gait_Identification(R(:, c));
        ncol = ncol + 1;
        if in.symmetric, vmin = min(vmin, abs(in.meanSpeed)); end
        if contains(a, 'IP'), nIP = nIP + 1; fprintf('  IP: %s col %d %s v %.2e\n', e.file, c, a, in.meanSpeed); end
    end
end
fprintf('legacy files %d, columns %d, IP columns %d, smallest |speed| of a symmetrical column %.3e\n', nnz(~asym), ncol, nIP, vmin);
end
