function files = BranchFloquetFiles(dataFolder, datasetName)
%BRANCHFLOQUETFILES Where the Floquet work on a branch file is kept.
%   FILES = BranchFloquetFiles(DATAFOLDER, DATASETNAME) for the branch file
%   DATAFOLDER/DATASETNAME (a .mat file holding RESULTS, 29xN) returns the
%   files of its Floquet analysis. They live in the subfolder _Floquet of
%   the data folder (the GUI lists only the .mat files directly in a data
%   folder, so the spectra never show up as branches):
%       folder     <DATAFOLDER>/_Floquet
%       analysis   <folder>/<stem>_floquet.mat    FloquetAnalysis_Quadruped_v2 output
%       partial    <folder>/<stem>_partial.mat    progress of a stopped run (resume)
%       log        <folder>/<stem>_floquet.log
%       critical   <folder>/<stem>_critical.mat   refined critical orbits
%       switching  <folder>/<stem>_switching.mat  branch-switching rays
%   where <stem> is DATASETNAME without its extension. Nothing is created.

    if nargin < 2 || isempty(dataFolder) || isempty(datasetName)
        error('BranchFloquetFiles:Input', 'A data folder and a dataset name are required.');
    end
    dataFolder = char(string(dataFolder));
    while numel(dataFolder) > 1 && any(dataFolder(end) == '/\')
        dataFolder(end) = [];
    end
    [~, stem] = fileparts(char(string(datasetName)));
    folder = fullfile(dataFolder, '_Floquet');
    files = struct('folder', folder, ...
        'analysis', fullfile(folder, [stem '_floquet.mat']), ...
        'partial', fullfile(folder, [stem '_partial.mat']), ...
        'log', fullfile(folder, [stem '_floquet.log']), ...
        'critical', fullfile(folder, [stem '_critical.mat']), ...
        'switching', fullfile(folder, [stem '_switching.mat']));
end
