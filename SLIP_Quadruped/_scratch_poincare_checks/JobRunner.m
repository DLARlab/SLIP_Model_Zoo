function JobRunner(queueFolder, runnerName)
%JOBRUNNER Run MATLAB job scripts dropped into a queue folder.
%   JobRunner(Q, NAME) is meant for a background `matlab -batch` process.
%   It polls Q/pending for *.m job scripts (oldest first), claims one by
%   renaming it into Q/running (an atomic rename, so several runners can
%   share one queue), runs it in its own workspace with the output written
%   to Q/logs/<job>.log, then moves it to Q/done or Q/failed.
%   Writing Q/STOP ends every runner after its current job; a runner also
%   ends after 12 hours without work. Q/heartbeat_<NAME>.txt shows the
%   runner is alive.
    sub = {'pending', 'running', 'done', 'failed', 'logs'};
    for i = 1:numel(sub)
        if ~isfolder(fullfile(queueFolder, sub{i})), mkdir(fullfile(queueFolder, sub{i})); end
    end
    heartbeat = fullfile(queueFolder, ['heartbeat_' runnerName '.txt']);
    idle = tic;
    while ~isfile(fullfile(queueFolder, 'STOP')) && toc(idle) < 12*3600
        WriteHeartbeat(heartbeat, 'idle');
        jobs = dir(fullfile(queueFolder, 'pending', '*.m'));
        if isempty(jobs)
            pause(5);
            continue;
        end
        [~, order] = sort([jobs.datenum]);
        job = jobs(order(1));
        claimed = fullfile(queueFolder, 'running', job.name);
        [ok, ~] = movefile(fullfile(queueFolder, 'pending', job.name), claimed);
        if ~ok
            continue;                     % another runner took it
        end
        WriteHeartbeat(heartbeat, ['running ' job.name]);
        [~, stem] = fileparts(job.name);
        logFile = fullfile(queueFolder, 'logs', [stem '.log']);
        status = RunJob(claimed, logFile, runnerName);
        movefile(claimed, fullfile(queueFolder, status, job.name));
        idle = tic;
    end
    WriteHeartbeat(heartbeat, 'stopped');
end

function status = RunJob(file, logFile, runnerName)
    rehash;
    diary(logFile); diary on;
    fprintf('== %s | start %s | runner %s\n', file, datestr(now, 31), runnerName); %#ok<TNOW1,DATST>
    t0 = tic;
    status = 'done';
    here = pwd;
    try
        EvaluateJob(fileread(file));
    catch ME
        status = 'failed';
        disp(getReport(ME, 'extended', 'hyperlinks', 'off'));
    end
    cd(here);
    fprintf('== %s | %s after %.1f s\n', file, status, toc(t0));
    diary off;
end

function EvaluateJob(code)
    eval(code);                           % own workspace per job
end

function WriteHeartbeat(file, state)
    fid = fopen(file, 'w');
    if fid > 0
        fprintf(fid, '%s | %s\n', datestr(now, 31), state); %#ok<TNOW1,DATST>
        fclose(fid);
    end
end
