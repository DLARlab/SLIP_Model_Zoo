function [cross, stride] = SectionCrossings(Z, Para, sec, stride)
%SECTIONCROSSINGS Describe the selected section's crossings on one stride.
%   [CROSS, STRIDE] = SectionCrossings(Z, Para, SEC) integrates Z = [X;E]
%   using ApexStructure. Supply STRIDE from the same orbit to reuse it.
%   SEC can be a section definition or a label accepted by PoincareSection.
%   CROSS contains every downward apex or the one scheduled leg event.
%
%   Each entry gives t, phase = t/T, signed rate, R1 (transversality), R2
%   (event separation) and regular = R1 && R2. event_gap and reset_gap
%   are the nearest other event and touchdown distances in units of T.
%   tied is a 1x8 mask in E order. At an event section all tied times are
%   set to zero in Z and state is the left limit of the tie cluster.
%   At an apex near an event, state describes the cluster's left limit,
%   while Z keeps the actual apex re-anchoring from ApexStructure.
%   is_start indicates t = 0. contact and n_stance describe the mode at
%   state, immediately before the first tied event when there is a tie.
%
%   See also PoincareSection, ApexStructure.

    sec = PoincareSection(sec);
    if nargin < 4, stride = []; end
    if numel(Z) ~= 22 || numel(Para) ~= 7
        error('SectionCrossings:InvalidInput', 'Z must have 22 entries [X;E] and Para 7 entries.');
    end
    if ~(isfinite(Z(22)) && Z(22) > 0) || any(~isfinite(Z(14:21)))
        error('SectionCrossings:InvalidTiming', 'Event times must be finite and the period must be positive.');
    end
    isApex = strcmp(sec.Type, 'apex');
    if isApex || isempty(stride)
        [apex, stride] = ApexStructure(Z, Para, stride, ...
            [sec.TransversalityTol sec.EventGapTol]);
    end
    Tp = stride.P(9);
    E = stride.P(1:8); E = E(:).';
    if isApex
        times = [apex.t];
    else
        times = E(sec.EventIndex);
    end

    template = struct('t', 0, 'phase', 0, 'rate', NaN, 'R1', false, ...
        'event_gap', NaN, 'reset_gap', NaN, 'tied', false(1,8), ...
        'R2', false, 'regular', false, 'state', zeros(13,1), ...
        'Z', zeros(22,1), 'is_start', false, 'n_stance', 0, 'contact', false(1,4));
    cross = repmat(template, 1, numel(times));
    for j = 1:numel(times)
        t = times(j);
        c = template;
        c.t = t; c.phase = t/Tp; c.is_start = (t == 0);
        dt = CircularOffsets(E, t, Tp);
        gap = abs(dt)/Tp;
        c.tied = (gap <= sec.TieTolerance);
        if isApex
            c.rate = apex(j).ddy;
            c.state = apex(j).state;
            c.Z = apex(j).Z;
            c.contact = apex(j).contact;
        else
            c.rate = EventRate(PreResetState(stride, t), Para, sec);
            gap(c.tied) = 0;
            gap(sec.EventIndex) = Inf;
        end
        if any(c.tied)
            cluster = find(c.tied);
            [~, first] = min(dt(cluster));
            firstTime = E(cluster(first));
            c.state = PreResetState(stride, firstTime);
            c.contact = LeftContact(firstTime, E);
        end
        if ~isApex
            shifted = mod(E - t, Tp);
            shifted(c.tied) = 0;
            c.Z = [c.state; shifted(:); Tp];
        end
        c.event_gap = min(gap);
        c.reset_gap = min(gap(1:2:7));
        c.R1 = abs(c.rate) >= sec.TransversalityTol;
        c.R2 = c.event_gap >= sec.EventGapTol;
        c.regular = c.R1 && c.R2;
        c.n_stance = nnz(c.contact);
        cross(j) = c;
    end
end

function dt = CircularOffsets(E, t, Tp)
    % A cluster spanning time zero can start just before the stored end.
    dt = E - t;
    later = dt > 0.5*Tp;
    earlier = dt < -0.5*Tp;
    dt(later) = dt(later) - Tp;
    dt(earlier) = dt(earlier) + Tp;
end

function state = PreResetState(stride, t)
    row = find(abs(stride.T(:) - t) < 1e-12, 1, 'first');
    if isempty(row)
        error('SectionCrossings:MissingEventState', 'No stride row at event time %.16g.', t);
    end
    state = stride.Y(row,2:14).';
end

function contact = LeftContact(t, E)
    td = E(1:2:7); lo = E(2:2:8);
    contact = ((td < lo) & (t > td & t <= lo)) ...
        | ((td > lo) & (t > td | t <= lo));
end

function rate = EventRate(X, Para, sec)
    lever = (mod(sec.LegIndex, 2) == 0) - Para(6);
    phi = X(4); dphi = X(5);
    hip = X(2) + lever*sin(phi);
    dHip = X(3) + lever*cos(phi)*dphi;
    theta = phi + X(sec.EliminatedState);
    dTheta = dphi + X(sec.EliminatedState + 1);
    if strcmp(sec.Type, 'touchdown')
        rate = dHip + Para(4)*sin(theta)*dTheta;
    else
        rate = (dHip*cos(theta) + hip*sin(theta)*dTheta)/cos(theta)^2;
    end
end
