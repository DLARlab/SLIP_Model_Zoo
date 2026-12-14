function results = LoadSeeds(seedFile, variable, stageName, cfg)
%LOADSEEDS Load a named candidate branch for the requested build stage.
    if ~isfile(seedFile)
        error([cfg.buildName ':MissingSeeds'], ...
            'Stage %s needs seed branch %s in the candidate file %s.', stageName, variable, seedFile);
    end
    saved = load(seedFile, variable);
    if ~isfield(saved, variable) || size(saved.(variable), 1) ~= 29 || isempty(saved.(variable))
        error([cfg.buildName ':MissingSeedBranch'], ...
            'Stage %s needs a nonempty 29-row seed branch %s in %s.', stageName, variable, seedFile);
    end
    results = saved.(variable);
end
