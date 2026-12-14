function DeleteTemporaryFile(fileName)
%DELETETEMPORARYFILE Remove a temporary file if it was left behind.

    if isfile(fileName)
        delete(fileName);
    end
end
