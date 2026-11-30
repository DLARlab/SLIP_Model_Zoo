function [apex, stride, nadir] = ApexStructure(Z, Para, stride, tol)
%APEXSTRUCTURE List every apex (dy = 0, ddy < 0) of one periodic stride.
%   [APEX, STRIDE] = ApexStructure(Z, Para) integrates one stride of the
%   22-entry solution Z = [X(1:13); E(1:9)] with the stored event times
%   (Quadrupedal_ZeroFun_v2 with 'skipSolve') and returns every downward
%   zero crossing of dy along the orbit, ordered by time from the stored
%   start. The stored start counts as an apex when |dy(0)| <= 1e-8 and
%   ddy(0) < 0.
%
%   ApexStructure(Z, Para, STRIDE) reuses STRIDE (fields T, Y, P, GRFs,
%   residual) from an earlier integration of the same Z.
%   ApexStructure(Z, Para, STRIDE, TOL) sets the regularity tolerances
%   TOL = [TransversalityTol EventGapTol] (default [1e-2 1e-4]):
%       R1  ddy <= -TransversalityTol
%       R2  circular distance to the nearest event >= EventGapTol*T
%   [APEX, STRIDE, NADIR] = ApexStructure(...) also lists the height
%   minima (upward zero crossings of dy, ddy > 0) with the same fields;
%   for them R1 reads ddy >= TransversalityTol. Continuation may track a
%   height minimum where no apex is usable; stored results stay at apexes.
%
%   APEX(k) fields:
%       t, phase          apex time and t/T
%       phase_to_BL_TD    ((tBL_TD - t) mod T)/T (tie-break key)
%       y, dphi, ddy      height, pitch rate, vertical acceleration
%       state             13x1 model state at the apex (dy set to 0)
%       Z                 22x1 solution re-anchored at the apex
%       contact           1x4 logical [BL FL BR FR]
%       n_stance          number of legs in stance at the apex
%       event_gap         distance to the nearest event as a fraction of T
%       R1, R2, regular   regularity flags (regular = R1 && R2)
%       is_start          true for the stored start point
%   STRIDE fields: T, Y, P, GRFs, residual, energy, energy_drift.
%
%   See BUILD_PLAN_Poincare_Floquet_v2.md, section 1.2 and 4.1.

    Z = Z(:); Para = Para(:);
    if numel(Z) ~= 22 || numel(Para) ~= 7
        error('ApexStructure:InvalidInput', ...
            'Z must have 22 entries [X;E] and Para 7 entries.');
    end
    if nargin < 3 || isempty(stride)
        stride = IntegrateStride(Z, Para);
    end
    if nargin < 4 || isempty(tol)
        tol = [1e-2 1e-4];
    end
    apex = DyZeros(Z, stride, tol, -1);
    if nargout > 2
        nadir = DyZeros(Z, stride, tol, +1);
    end
end

%% Zero crossings of dy
function list = DyZeros(Z, stride, tol, direction)
% direction = -1: apexes (dy from + to -); +1: height minima (dy from - to +).
    T = stride.T(:); Y = stride.Y; P = stride.P(:);
    Tp = P(9); E = P(1:8);
    ddyAll = sum(stride.GRFs(:,9:12), 2) - 1;          % M = g = 1
    segments = SmoothSegments(T);
    tolT = 1e-7*Tp;

    %% Locate the crossings
    found = zeros(0,2);                                 % [time, segment]
    if abs(Y(1,4)) <= 1e-8 && direction*ddyAll(1) > 0
        found(end+1,:) = [0, 1];
    end
    for s = 1:size(segments,1)
        for j = segments(s,1):segments(s,2)-1
            a = -direction*Y(j,4); b = -direction*Y(j+1,4);
            if ~(a > 0 && b <= 0), continue; end
            h = T(j+1) - T(j);
            if b == 0
                u = 1;
            else
                u = fzero(@(v) HermiteValue(v, a, b, -direction*ddyAll(j)*h, ...
                    -direction*ddyAll(j+1)*h), [0 1]);
            end
            tau = T(j) + u*h;
            if tau < tolT || tau > Tp - tolT, continue; end
            found(end+1,:) = [tau, s]; %#ok<AGROW>
        end
    end
    found = sortrows(found, 1);

    %% Describe each crossing
    template = struct('t',0,'phase',0,'phase_to_BL_TD',0,'y',0,'dphi',0, ...
        'ddy',0,'state',zeros(13,1),'Z',zeros(22,1),'contact',false(1,4), ...
        'n_stance',0,'event_gap',0,'R1',false,'R2',false,'regular',false, ...
        'is_start',false);
    list = repmat(template, 1, size(found,1));
    for k = 1:size(found,1)
        tau = found(k,1);
        a = template;
        a.t = tau; a.phase = tau/Tp;
        a.phase_to_BL_TD = mod(E(1) - tau, Tp)/Tp;
        a.is_start = (tau == 0);
        if a.is_start
            a.state = Y(1,2:14).'; a.ddy = ddyAll(1);
            a.Z = [Z(1:13); E; Tp];
        else
            idx = segments(found(k,2),1):segments(found(k,2),2);
            [st, a.ddy] = StateAt(T(idx), Y(idx,:), ddyAll(idx), tau);
            a.state = st(2:14).'; a.state(3) = 0;
            a.Z = [a.state; mod(E - tau, Tp); Tp];
        end
        a.y = a.state(2); a.dphi = a.state(5);
        for L = 1:4
            a.contact(L) = InContact(tau, E(2*L-1), E(2*L));
        end
        a.n_stance = nnz(a.contact);
        d = abs(mod(E - tau + 0.5*Tp, Tp) - 0.5*Tp);
        a.event_gap = min(d)/Tp;
        a.R1 = direction*a.ddy >= tol(1);            % apex: ddy <= -tol, minimum: ddy >= tol
        a.R2 = a.event_gap >= tol(2);
        a.regular = a.R1 && a.R2;
        list(k) = a;
    end
end

%% Stride integration and energy
function stride = IntegrateStride(Z, Para)
    [res, T, Y, P, GRFs] = Quadrupedal_ZeroFun_v2(Z(:).', Para(:).', 'skipSolve');
    stride = struct('T', T, 'Y', Y, 'P', P, 'GRFs', GRFs, 'residual', res(:));
    stride.energy = TorsoEnergy(T, Y, P, Para);
    stride.energy_drift = max(abs(stride.energy - stride.energy(1)));
end

function H = TorsoEnergy(T, Y, P, Para)
    % H = (dx^2+dy^2)/2 + J*dphi^2/2 + y + stance spring energy (M = g = 1)
    k = Para(1); J = Para(3); l = Para(4); lb = Para(6); kr = Para(7);
    kb = 2*k/(1+1/kr); kf = 2*k/(1+kr);
    yB = Y(:,3) - lb*sin(Y(:,5)); yF = Y(:,3) + (1-lb)*sin(Y(:,5));
    H = 0.5*(Y(:,2).^2 + Y(:,4).^2) + Y(:,3);
    if isfinite(J), H = H + 0.5*J*Y(:,6).^2; end
    hip = {yB, yF, yB, yF}; stiff = [kb kf kb kf]; angle = [7 9 11 13];
    for L = 1:4
        on = InContact(T(:), P(2*L-1), P(2*L));
        len = hip{L}(on)./cos(Y(on,angle(L)) + Y(on,5));
        H(on) = H(on) + 0.5*stiff(L)*(l - len).^2;
    end
end

%% Interpolation helpers
function segments = SmoothSegments(T)
    % Rows written at events repeat the event time; split there.
    breaks = find(diff(T(:)) <= 0);
    first = [1; breaks + 1]; last = [breaks; numel(T)];
    keep = last - first >= 1;
    segments = [first(keep), last(keep)];
end

function v = HermiteValue(u, y0, y1, m0, m1)
    v = (2*u^3-3*u^2+1)*y0 + (u^3-2*u^2+u)*m0 + (-2*u^3+3*u^2)*y1 + (u^3-u^2)*m1;
end

function [state, ddy] = StateAt(Ts, Ys, Ds, tau)
    if numel(Ts) >= 4
        state = interp1(Ts, Ys, tau, 'spline');
        ddy = interp1(Ts, Ds, tau, 'spline');
    else
        state = interp1(Ts, Ys, tau, 'linear');
        ddy = interp1(Ts, Ds, tau, 'linear');
    end
end

function c = InContact(t, td, lo)
    if td < lo
        c = t > td & t < lo;
    else
        c = t < lo | t > td;
    end
end
