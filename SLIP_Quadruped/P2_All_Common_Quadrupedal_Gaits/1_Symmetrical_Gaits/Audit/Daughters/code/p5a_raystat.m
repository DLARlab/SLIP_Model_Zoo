function p5a_raystat(files)
for k = 1:numel(files)
    D = load(files{k}, 'results', 'continuationInfo', 'ray');
    r = D.results; run = D.continuationInfo.daughter_run;
    fprintf('%s | radius %.3g steps %d | %d columns | dx [%.4g %.4g] | y [%.4g %.4g] | crossing columns %d-%d\n', ...
        files{k}, run.radius, run.steps, size(r, 2), min(r(1,:)), max(r(1,:)), min(r(2,:)), max(r(2,:)), D.ray.columns);
end
end
