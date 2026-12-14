function p5b_census(setNames)
% Census of every non-certified Phase 5a ray: label at its end, speed, travel.
root = 'P2_All_Common_Quadrupedal_Gaits';
if nargin < 1
    setNames = {'10_20_0p85_ll0p65', '10_20_0p85_ll0p7', '10_20_1_ll0p8', '10_20_2'};
end
for s = 1:numel(setNames)
    set = setNames{s};
    folder = fullfile(root, '1_Symmetrical_Gaits', set, '_logs', 'daughters');
    records = dir(fullfile(folder, '*_daughters.mat'));
    fprintf('\n==== %s\n', set);
    for k = 1:numel(records)
        R = load(fullfile(folder, records(k).name), 'rays', 'crossings');
        stem = erase(records(k).name, ['_' set '_daughters.mat']);
        for j = 1:numel(R.rays)
            ray = R.rays(j);
            if strcmp(ray.status, 'certified'), continue; end
            c = R.crossings(ray.crossing);
            file = fullfile(root, ray.file);
            [~, rayStem] = fileparts(file);
            rayStem = erase(rayStem, ['_' set]);
            if ~isfile(file)
                fprintf('%-14s %-9s %-9s %-20s missing file\n', stem, mat2str(c.columns), ray.status, rayStem);
                continue;
            end
            D = load(file, 'results');
            X = D.results;
            last = X(:, end);
            v = NaN; lab = '?';
            try
                adm = ContactAdmissibility(last);
                v = adm.meanSpeed;
            catch
            end
            try
                lab = Gait_Identification(last);
            catch
            end
            sig = OrbitSignature(last);
            fprintf('%-14s %-9s n%-2d %-9s %-20s %-8s col %2d dx [%7.4f %7.4f] v_end %8.4f y [%6.3f %6.3f] T_end %6.3f H_end %7.4f med %.2e trav %.2e\n', ...
                stem, mat2str(c.columns), c.kernel_dimension, ray.status, rayStem, char(lab), size(X, 2), ...
                min(X(1, :)), max(X(1, :)), v, min(X(2, :)), max(X(2, :)), X(22, end), exp(sig(9)), ...
                ray.median_distance, ray.travelled_distance);
        end
    end
end
end
