function e2closed()
% Diagnose the E2 'stopped' outcomes: follow the daughter at the stopped
% points and print its speed, fore split and closest earlier column.
cfg = EventMapSettings();
cases = {struct('name', 'J2p10_ll0p80', 'route', [2.1 2.1; 1.0 0.8]), ...
         struct('name', 'up_k5', 'route', [1.99465725; 1.02850968])};
here = fileparts(mfilename('fullpath'));
for c = 1:numel(cases)
    item = cases{c};
    fprintf('\n===== %s =====\n', item.name);
    state = E2StartState('10_20_2');
    ok = true;
    for leg = 1:size(item.route, 2)
        [state, carry] = E2Carry(state, item.route(:, leg));
        fprintf('carry leg %d to (%.8g, %.8g): %s %s\n', leg, item.route(1, leg), item.route(2, leg), ...
            carry.status, carry.message);
        if ~strcmp(carry.status, 'ok'), ok = false; break; end
    end
    if ~ok, continue; end
    adm = ContactAdmissibility([state.Zc; state.Para]);
    fprintf('crossing speed %.6f energy %.6f period %.6f multiplier %s\n', adm.meanSpeed, ...
        state.energy, state.Zc(22), mat2str(state.multiplier, 6));
    opts = cfg.e2.follow;
    opts.Measure = @ForeSplit;
    opts.Verbose = true;
    result = FollowDaughter_Quadruped_v2(state.Zc, state.Para, state.bifurcation, state.parent, opts);
    fprintf('status %s | %s | columns %d | flags %s\n', result.status, result.message, ...
        size(result.columns, 2), strjoin(result.flags, ' / '));
    n = size(result.columns, 2);
    X = result.columns(1:22, :);
    fprintf('col  speed      split      T        dist-to-col1  nearest-earlier(col,dist)\n');
    for k = unique([1:5:n, max(1, n-12):n])
        d1 = norm(X(:, k) - X(:, 1));
        if k > 3
            dd = vecnorm(X(:, 1:k-3) - X(:, k), 2, 1);
            [dm, im] = min(dd);
        else
            dm = NaN; im = NaN;
        end
        fprintf('%4d %9.5f %+10.6f %9.6f %10.5f   %4d %10.6f\n', k, result.speeds(k), ...
            result.measures(k), X(22, k), d1, im, dm);
    end
    save(fullfile(here, ['e2closed_' item.name '.mat']), 'result', 'state');
end
end
