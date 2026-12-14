function [branchFolder, pattern, prefix, tag] = BranchLocation(branchId, params)
%BRANCHLOCATION Resolve the folder and stored naming parts for a branch ID.
%   BRANCHID combines the continuum, family and optional speed tag, such as
%   'C1_BG' or 'C2_FG_H'. The returned TAG includes its leading underscore.

    parts = split(string(branchId), '_');
    continuum = parts(1);
    branchFolder = fullfile(params.folder, char(continuum));
    prefix = [char(continuum) '_'];
    tag = '';
    if numel(parts) == 3
        tag = ['_' char(parts(3))];
    end
    if continuum == "C0" && isempty(tag)
        pattern = sprintf('%s*.mat', branchId);
    else
        pattern = sprintf('%s%s?%s_%s.mat', prefix, parts(2), tag, params.name);
    end
end
