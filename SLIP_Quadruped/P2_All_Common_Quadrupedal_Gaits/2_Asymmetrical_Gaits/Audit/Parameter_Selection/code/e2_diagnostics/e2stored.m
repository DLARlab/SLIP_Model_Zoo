function e2stored()
% e2stored: the +1 crossings stored for BG2 at the four built sets, with speed and kernel symmetry.
root = 'P2_All_Common_Quadrupedal_Gaits/2_Asymmetrical_Gaits';
sets = {'10_20_0p85_ll0p65','10_20_0p85_ll0p7','10_20_1_ll0p8','10_20_2'};
for i = 1:numel(sets)
    f = fullfile(root, sets{i}, 'C2', '_Floquet', ['C2_BG2_' sets{i} '_floquet.mat']);
    s = load(f); R = s.results; fr = s.floquet_results;
    v = nan(1, size(R,2));
    for k = 1:size(R,2), a = ContactAdmissibility(R(:,k)); v(k) = a.meanSpeed; end
    fprintf('\n== %s: BG2 %d columns, speed %.3f..%.3f\n', sets{i}, size(R,2), min(v), max(v));
    b = fr.bifurcations;
    if isstruct(b)
        fn = fieldnames(b); fprintf('   bifurcations fields: %s\n', strjoin(fn', ' '));
        for j = 1:numel(b)
            c = b(j); cols = [];
            if isfield(c,'columns'), cols = c.columns; elseif isfield(c,'indices'), cols = c.indices; end
            ty = ''; if isfield(c,'type'), ty = char(string(c.type)); end
            if ~isempty(cols), sp = v(min(max(cols(1),1),numel(v))); else, sp = NaN; end
            fprintf('   %2d type %-6s cols %s speed %.3f\n', j, ty, mat2str(cols), sp);
        end
    else
        disp(b);
    end
    c = load(strrep(f, 'floquet.mat', 'critical.mat')); cr = c.critical;
    for j = 1:numel(cr)
        sp = v(cr(j).columns(1));
        md = cr(j).mode; if ~ischar(md) && ~isstring(md), md = mat2str(md, 4); end
        fprintf('   critical %d: %s type %s cols %s speed %.3f mode %s\n', j, char(string(cr(j).key)), char(string(cr(j).type)), mat2str(cr(j).columns), sp, char(string(md)));
    end
end
end
