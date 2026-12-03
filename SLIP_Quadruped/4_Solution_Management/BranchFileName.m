function name = BranchFileName(results, abbr, folder)
%BRANCHFILENAME File name of a solution branch: <abbr>_<kl>_<ks>_<J>.mat
%   NAME = BranchFileName(RESULTS) names the branch RESULTS (29xN) after its
%   gait and its parameters (rows 23:29 of the first column = kl, ks, J,
%   ll, osa, lb, krl):
%       <abbr>_<kl>_<ks>_<J>.mat                e.g. BE2_10_20_2.mat
%   followed by _<key><value> for each of ll, osa, lb, krl that is not at
%   its default (1, 0, 0.5, 1):  HG2_10_20_2p5_lb0p6.mat. ABBR is the gait
%   label of the branch (Gait_Identification, 10 columns). Values are
%   written by FileValueToken (no decimal point: 2p5, n0p5). A new branch
%   has no continuum prefix: C<k>_ is added when it is sorted into its
%   continuum folder (README.md, Names).
%   BranchFileName(RESULTS, ABBR) uses ABBR instead of the label ('' =
%   label), e.g. 'C2_HG2_H' for a 2D scan or a parameter-varying run of
%   C2_HG2_H_10_20_2 (BranchNameParts: prefix and family of the source).
%   BranchFileName(RESULTS, ABBR, FOLDER) adds _dup2, _dup3, ... when the
%   name is already taken in FOLDER.
%
%   See also BranchNameParts, FileValueToken, Gait_Identification.

    if nargin < 2 || isempty(abbr)
        try
            [~, abbr, ~, ~, info] = Gait_Identification(results);   % with the parameter rows: IP when in place
            if ~info.valid, abbr = 'Unknown'; end
        catch
            abbr = 'Unknown';
        end
    end
    abbr = regexprep(char(string(abbr)), '[^A-Za-z0-9_-]+', '_');   % 'TR-W' keeps its dash
    Para = results(23:29, 1);
    stem = sprintf('%s_%s_%s_%s', abbr, FileValueToken(Para(1)), ...
        FileValueToken(Para(2)), FileValueToken(Para(3)));
    keys = {'ll', 'osa', 'lb', 'krl'};
    defaults = [1 0 0.5 1];
    for k = 1:4
        if abs(Para(3 + k) - defaults(k)) > 1e-12
            stem = sprintf('%s_%s%s', stem, keys{k}, FileValueToken(Para(3 + k)));
        end
    end
    name = [stem '.mat'];
    if nargin >= 3 && ~isempty(folder)
        k = 2;
        while isfile(fullfile(folder, name))
            name = sprintf('%s_dup%d.mat', stem, k);
            k = k + 1;
        end
    end
end
