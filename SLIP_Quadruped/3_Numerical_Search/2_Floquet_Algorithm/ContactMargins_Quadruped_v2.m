function m = ContactMargins_Quadruped_v2(Z, Para)
%CONTACTMARGINS_QUADRUPED_V2 Measure the contact rule margins of one orbit.
%   M = ContactMargins_Quadruped_v2(Z, PARA) takes a 22-entry periodic orbit
%   Z and its 7 model parameters PARA. M contains valid, meanSpeed, energy,
%   tdRate (the four touchdown angle rates), and pull (the push margin).
%   The margin is the smallest of the touchdown compression rate, liftoff
%   extension rate, and force divided by kl*ll at stance phases 0.02-0.98
%   over all legs. M.pullLeg gives the limiting leg (1 BL, 2 FL, 3 BR, 4 FR)
%   and M.phase its stance phase (0 touchdown, 1 liftoff).
%
%   See also ContactAdmissibility, RuleBoundaryRefinement_Quadruped_v2.

    m = struct('valid', false, 'meanSpeed', NaN, 'energy', NaN, 'tdRate', NaN(4,1), ...
        'pull', NaN, 'pullLeg', NaN, 'phase', NaN);
    try
        [~, t, Y, P, G] = Quadrupedal_ZeroFun_v2(Z(:).', Para(:).', 'skipSolve');
    catch
        return;
    end
    if isempty(t) || any(~isfinite(Y(:))), return; end
    t = t(:); T = Z(22);
    m.meanSpeed = (Y(end,1) - Y(1,1))/(t(end) - t(1));
    adm = ContactAdmissibility([Z(:); Para(:)]);
    m.energy = adm.energy; m.tdRate = adm.tdRate;
    lb = Para(6); l = Para(4);
    pull = inf(1,4); at = NaN(1,4);
    for L = 1:4
        td = mod(P(2*L-1), T); lo = mod(P(2*L), T);
        dur = mod(lo - td, T);
        if dur <= 0, continue; end
        % ends of stance: the leg must shorten after touchdown and lengthen
        % before liftoff (the force is zero there and grows from, or falls to,
        % zero); compression rate -dlen/dt at touchdown, dlen/dt at liftoff
        q = [-LengthRate(Y(EventRow(t, td), :), L, lb), LengthRate(Y(EventRow(t, lo), :), L, lb)];
        s = [0 1];
        % inside stance: the leg force over rest length (away from the ends,
        % where it is zero)
        ph = mod(t - td, T)/dur;
        in = ph >= 0.02 & ph <= 0.98;
        if any(in)
            [f, k] = min(G(in, L)/(Para(1)*l));
            phs = ph(in); q(3) = f; s(3) = phs(k);
        end
        [pull(L), k] = min(q); at(L) = s(k);
    end
    [m.pull, m.pullLeg] = min(pull);
    m.phase = at(m.pullLeg);
    m.valid = isfinite(m.pull);
end

function k = EventRow(t, te)
    % row of the event time (the integration restarts there); te = 0 is the
    % last row of the stride
    k = find(abs(t - te) < 1e-12, 1, 'first');
    if isempty(k) || te < 1e-12, k = numel(t); end
end

function r = LengthRate(y, L, lb)
    % d(leg length)/dt with the foot on the ground: hip velocity along the
    % leg (foot to hip). Columns of y: x dx y dy phi dphi, then angle and
    % rate of BL FL BR FR; the hind hips sit lb behind the centre of mass,
    % the fore hips 1-lb ahead.
    phi = y(5); dphi = y(6); aa = y(5 + 2*L) + phi;
    if mod(L, 2) == 1
        hv = [y(2) + lb*sin(phi)*dphi, y(4) - lb*cos(phi)*dphi];
    else
        hv = [y(2) - (1 - lb)*sin(phi)*dphi, y(4) + (1 - lb)*cos(phi)*dphi];
    end
    r = -hv(1)*sin(aa) + hv(2)*cos(aa);
end
