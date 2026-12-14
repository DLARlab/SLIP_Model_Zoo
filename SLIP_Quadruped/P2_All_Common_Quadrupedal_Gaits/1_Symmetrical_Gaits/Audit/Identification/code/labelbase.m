function labelbase(outFile)
% Label of every column of every stored asymmetrical branch/ray and every legacy symmetrical branch.
roots = {'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits', 'P2_All_Common_Quadrupedal_Gaits/1_Symmetrical_Gaits/Legacy_S1'};
files = {};
for r = roots
    f = dir(fullfile(r{1}, '**', '*.mat'));
    f = f(~contains({f.folder}, '_Floquet') & ~contains({f.folder}, 'Audit'));
    files = [files, fullfile({f.folder}, {f.name})]; %#ok<AGROW>
end
fprintf('Gait_Identification used: %s\n', which('Gait_Identification'));
L = struct('file', {}, 'abbr', {}, 'key', {}, 'flights', {}, 'maxStance', {}, 'inPlace', {}, 'symmetric', {});
t0 = tic; ncol = 0;
for k = 1:numel(files)
    try
        S = load(files{k}, 'results');
    catch
        continue;
    end
    if ~isfield(S, 'results') || size(S.results, 1) ~= 29, continue; end
    R = S.results; n = size(R, 2);
    e = struct('file', erase(files{k}, [pwd '/']), 'abbr', strings(1,n), 'key', strings(1,n), 'flights', NaN(1,n), 'maxStance', NaN(1,n), 'inPlace', false(1,n), 'symmetric', false(1,n));
    for c = 1:n
        [~, a, ~, ~, in] = Gait_Identification(R(:,c));
        e.abbr(c) = a; e.key(c) = string(in.key); e.flights(c) = in.flights; e.maxStance(c) = in.maxStance; e.inPlace(c) = in.inPlace; e.symmetric(c) = in.symmetric;
    end
    L(end+1) = e; %#ok<AGROW>
    ncol = ncol + n;
    if mod(numel(L), 25) == 0, fprintf('%d files, %d columns, %.0f s\n', numel(L), ncol, toc(t0)); end
end
save(outFile, 'L');
fprintf('done: %d files, %d columns, %.0f s\n', numel(L), ncol, toc(t0));
end
