function EnsureFolder(folderName)
%ENSUREFOLDER Create a build directory when it is missing.
    if ~isfolder(folderName)
        [made, mkdirMessage] = mkdir(folderName);
        if ~made
            error('BuildC0C1:MakeFolder', 'Could not create %s. %s', folderName, mkdirMessage);
        end
    end
end
