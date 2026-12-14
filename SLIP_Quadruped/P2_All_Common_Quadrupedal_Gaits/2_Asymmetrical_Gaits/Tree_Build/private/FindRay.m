function [results, rayFile] = FindRay(parentFile, parentId, symmetry, expectedSpeed, cfg)
%FINDRAY Load the lowest-numbered ray from a parent near the expected speed.
%   PARENTID includes the continuum. Leave SYMMETRY empty to accept any ray.

    continuum = extractBefore(string(parentId), '_');
    parentName = continuum + "/" + FileLeaf(parentFile);
    rayFolder = fullfile(fileparts(parentFile), '_Rays');
    entries = dir(fullfile(rayFolder, '*.mat'));
    rayNumber = inf;
    rayFile = "";
    for j = 1:numel(entries)
        if entries(j).isdir
            continue;
        end
        candidate = fullfile(entries(j).folder, entries(j).name);
        saved = load(candidate, 'ray');
        if ~isfield(saved, 'ray')
            continue;
        end
        ray = saved.ray;
        if strcmp(ray.parent, parentName) && abs(ray.mean_speed - expectedSpeed) <= cfg.raySpeedTolerance && ...
                (isempty(symmetry) || strcmp(ray.symmetry, symmetry)) && ray.number < rayNumber
            rayNumber = ray.number;
            rayFile = string(candidate);
        end
    end
    if rayFile == ""
        error([cfg.buildName ':MissingRay'], ...
            'Missing ray from %s near mean speed %.3f. Run stage %s first.', ...
            parentName, expectedSpeed, cfg.daughterStages.(parentId));
    end
    saved = load(rayFile, 'results');
    results = saved.results;
end
