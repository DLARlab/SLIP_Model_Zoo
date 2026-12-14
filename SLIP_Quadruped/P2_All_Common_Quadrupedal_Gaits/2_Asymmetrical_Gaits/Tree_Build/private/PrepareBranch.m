function [branchFile, record] = PrepareBranch(results, branchId, params, cfg)
%PREPAREBRANCH Regulate and verify branch results before saving a record.

    if isempty(results)
        error([cfg.buildName ':EmptyBranch'], 'No columns to store for %s.', branchId);
    end
    [results, section_info] = PoincareSectionRegulation(results);
    if ~all(results(23:29, :) == params.P, 'all')
        error([cfg.buildName ':WrongParameters'], ...
            'Parameter rows differ from %s in branch %s.', params.name, branchId);
    end
    status = {section_info.status};
    invalid = find(~ismember(status, {'canonical', 'shifted'}), 1);
    if ~isempty(invalid)
        error([cfg.buildName ':SectionRegulation'], ...
            'Branch %s column %d has section status %s.', branchId, invalid, status{invalid});
    end
    results = RepairColumns(results, params.P, branchId, cfg);
    for j = 1:size(results, 2)
        residual = Quadrupedal_ZeroFun_v2(results(1:22, j), params.P, 'skipSolve');
        residualNorm = norm(residual(:), inf);
        if isempty(residual) || ~(residualNorm <= cfg.residualTolerance)
            error([cfg.buildName ':BranchResidual'], ...
                'Branch %s column %d has residual %.3g.', branchId, j, residualNorm);
        end
    end
    [~, label] = Gait_Identification(results);
    [branchFolder, pattern, prefix, tag] = BranchLocation(branchId, params);
    fileName = BranchFileName(results, [prefix char(label) tag]);
    if isempty(regexp(fileName, ['^' regexptranslate('wildcard', pattern) '$'], 'once'))
        error([cfg.buildName ':WrongFamily'], 'Gait label %s gives %s, expected %s.', label, fileName, pattern);
    end
    branchFile = string(fullfile(branchFolder, fileName));
    record = struct('results', results, 'section_info', section_info);
end
