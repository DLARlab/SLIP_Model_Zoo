function folder = ResultFolder(dataFolder, kind)
%RESULTFOLDER Subfolder of a data folder that holds one kind of result.
%   FOLDER = ResultFolder(DATAFOLDER, KIND) returns DATAFOLDER/_<KIND> and
%   creates it when it is missing. The GUI writes its results there, so a
%   data folder holds only its branches plus these subfolders:
%       _Continuation   1D-continuation and parameter-varying branches
%                       (and their temporary progress file)
%       _Rays           branches continued from Floquet rays
%       _Scans          2D-scan runs, one subfolder per run
%       _Solved         single solved solutions (Solve tab)
%       _Media          GIF, Video and Keyframes exports
%       _Floquet        Floquet work on the branches (BranchFloquetFiles)
%   Each subfolder is a data folder of its own: open it in the GUI to work
%   on its branches; their Floquet work goes to its own _Floquet.

    kinds = {'Continuation', 'Rays', 'Scans', 'Solved', 'Media', 'Floquet'};
    kind = char(string(kind));
    if ~any(strcmp(kind, kinds))
        error('ResultFolder:Kind', 'Unknown result kind "%s" (%s).', kind, strjoin(kinds, ', '));
    end
    folder = fullfile(char(string(dataFolder)), ['_' kind]);
    if ~isfolder(folder)
        [ok, message] = mkdir(folder);
        if ~ok
            error('ResultFolder:Create', 'Cannot create "%s": %s', folder, message);
        end
    end
end
