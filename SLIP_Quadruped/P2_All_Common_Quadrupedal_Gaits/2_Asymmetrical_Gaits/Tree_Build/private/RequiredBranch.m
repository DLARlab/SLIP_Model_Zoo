function branchFile = RequiredBranch(branchId, params, cfg)
%REQUIREDBRANCH Find a stored branch or identify its producing stage.

    branchFile = FindBranch(branchId, params);
    if branchFile ~= ""
        return;
    end
    buildNames = {'BuildC0C1', 'BuildC2'};
    products = {cfg.productsC0C1, cfg.productsC2};
    for k = 1:numel(buildNames)
        productsByStage = products{k};
        stages = fieldnames(productsByStage);
        for j = 1:numel(stages)
            stageName = stages{j};
            if any(productsByStage.(stageName) == branchId)
                command = "stage " + stageName;
                if ~strcmp(buildNames{k}, cfg.buildName)
                    command = buildNames{k} + " " + command;
                end
                error([cfg.buildName ':MissingBranch'], 'Missing %s branch for %s. Run %s first.', ...
                    branchId, params.name, command);
            end
        end
    end
    error([cfg.buildName ':MissingBranch'], 'Missing %s branch for %s.', branchId, params.name);
end
