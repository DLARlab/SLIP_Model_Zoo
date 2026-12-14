function SaveBranch(branchFile, record, sourceFile, build)
%SAVEBRANCH Save a prepared branch with its source and build metadata.

    record.source_file = sourceFile;
    record.source_columns = 1:size(record.results, 2);
    record.build = build;
    temporary = [tempname(char(fileparts(branchFile))) '.tmp'];
    temporaryCleanup = onCleanup(@() DeleteTemporaryFile(temporary));
    save(temporary, '-struct', 'record');
    PublishFile(temporary, branchFile, false);
    clear temporaryCleanup
end
