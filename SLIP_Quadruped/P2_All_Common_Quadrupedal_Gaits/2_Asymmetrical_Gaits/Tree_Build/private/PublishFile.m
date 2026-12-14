function PublishFile(temporary, destination, replaceExisting)
%PUBLISHFILE Move a completed temporary file to its final name.

    if replaceExisting
        [moved, moveMessage] = movefile(temporary, destination, 'f');
    else
        [moved, moveMessage] = movefile(temporary, destination);
    end
    if ~moved
        error('BuildC0C1:PublishFailed', 'Could not publish %s. %s', destination, moveMessage);
    end
end
