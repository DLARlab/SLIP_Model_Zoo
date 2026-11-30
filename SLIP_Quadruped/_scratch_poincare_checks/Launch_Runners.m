% Launch_Runners  Start background MATLAB job runners on the queue folder.
rootQ = '/Users/nanyoujiayu/Documents/GitHub/SLIP_Model_Zoo/SLIP_Quadruped';
scratch = fullfile(rootQ, '_scratch_poincare_checks');
queue = fullfile(scratch, 'queue');
if ~isfolder(queue), mkdir(queue); end
if isfile(fullfile(queue, 'STOP')), delete(fullfile(queue, 'STOP')); end
mb = fullfile(matlabroot, 'bin', 'matlab');
for r = 1:4
    name = sprintf('R%d', r);
    cmd = sprintf('"%s" -batch "addpath(''%s''); JobRunner(''%s'', ''%s'')" > "%s" 2>&1 &', ...
        mb, scratch, queue, name, fullfile(queue, ['runner_' name '.log']));
    fprintf('runner %s: status %d\n', name, system(cmd));
end
