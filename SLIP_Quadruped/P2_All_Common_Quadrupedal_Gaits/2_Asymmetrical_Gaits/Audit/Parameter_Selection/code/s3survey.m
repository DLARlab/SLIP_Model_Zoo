function s3survey()
% Survey the old S3 gallop parameter-variation files (read-only).
root = '/Users/nanyoujiayu/Documents/GitHub/SLIP_Quadruped/S3_Galloping_Gaits_Para_Varing';
files = dir(fullfile(root, '**', '*.mat'));
rows = {};
for f = files.'
    rel = erase(fullfile(f.folder, f.name), [root filesep]);
    try
        s = load(fullfile(f.folder, f.name));
    catch err
        fprintf('%s | load failed: %s\n', rel, err.message); continue;
    end
    vars = fieldnames(s); R = [];
    for v = vars.'
        x = s.(v{1});
        if isnumeric(x) && size(x,1) == 29 && size(x,2) >= 1, R = x; vname = v{1}; break; end
    end
    if isempty(R), fprintf('%s | no 29-row variable (vars: %s)\n', rel, strjoin(vars, ',')); continue; end
    P = R(23:29,:); Pu = unique(round(P.',6), 'rows');
    a = ContactAdmissibility(R);
    idx = unique(round(linspace(1, size(R,2), 5)));
    res = arrayfun(@(j) norm(Quadrupedal_ZeroFun_v2(R(1:22,j), R(23:29,j), 'skipSolve'), inf), idx);
    lab = ""; try, [~, lab] = Gait_Identification(R(:, ceil(end/2))); catch, end
    if size(Pu,1) == 1, ps = mat2str(Pu, 4); else
        varying = find(max(P,[],2) - min(P,[],2) > 1e-9).';
        ps = sprintf('%s; varies row %s from %.4g to %.4g', mat2str(Pu(1,:),4), mat2str(varying), min(P(varying(1),:)), max(P(varying(1),:)));
    end
    fprintf('%s | %s %d cols | P %s | speed %.3f..%.3f | E %.3f..%.3f | push %d/%d retract %d | label %s | residual max %.1e\n', ...
        rel, vname, size(R,2), ps, min(a.meanSpeed), max(a.meanSpeed), min(a.energy), max(a.energy), nnz(a.push), size(R,2), nnz(a.retract), lab, max(res));
    rows(end+1,:) = {string(rel), size(R,2), string(ps), min(a.meanSpeed), max(a.meanSpeed), min(a.energy), max(a.energy), nnz(a.push), nnz(a.retract), string(lab), max(res)}; %#ok<AGROW>
end
T = cell2table(rows, 'VariableNames', {'file','columns','parameters','speed_min','speed_max','energy_min','energy_max','pushing','retracting','label','max_residual'});
writetable(T, '/private/tmp/claude-501/s/958974890817/scratchpad/s3_survey.csv');
end
