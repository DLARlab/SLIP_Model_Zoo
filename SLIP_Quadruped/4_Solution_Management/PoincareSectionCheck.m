function [T, summary] = PoincareSectionCheck(results, sec)
%POINCARESECTIONCHECK Check the stored section and continuity of a branch.
%   [T, SUMMARY] = PoincareSectionCheck(RESULTS, SEC) returns one row per
%   column of the 29xN branch. SEC is a section label or definition (see
%   PoincareSection). An apex column is on section when its start is an
%   apex. An event column is on section when its anchor time is exactly
%   zero. The residual is NaN where the event anchor is off section or
%   integration fails. Apex crossing diagnostics refer to the start apex
%   if present and the first apex encountered in the stride otherwise.
%
%   FLIGHTS counts circular gaps between stance intervals longer than
%   SEC.TieTolerance times the period. STEP_STATE and STEP_BODY give the
%   distances to the next column. The final row has NaN steps and false
%   pair flags. BREAK_STATE and BREAK_BODY use the BranchBreaks criteria.
%   STEP_LIVE includes the body state, leg angles, period and all eight
%   circular event-phase differences scaled by the left column's period.
%   It includes a leg rate only if that leg is in swing and its touchdown
%   is untied in both left-limit crossing masks. A failed integration,
%   missing start apex or NaN column gives a NaN step. BREAK_LIVE uses the
%   BranchBreaks thresholds with NaN steps omitted from the median and NaN
%   neighbours treated as missing.
%   RESET_CROSSING marks a jump greater than half a cycle in the wrapped
%   phase of another leg's touchdown relative to the event section.
%   SUMMARY contains the corresponding counts and maximum measured residual.
%
%   See also PoincareSectionShift, SectionCrossings, BranchBreaks.

    if nargin < 2, sec = PoincareSection(); else, sec = PoincareSection(sec); end
    if ~isnumeric(results) || ~isreal(results) || ~ismatrix(results) || size(results,1) ~= 29
        error('PoincareSectionCheck:InvalidResults', 'results must be a real numeric 29-by-N branch.');
    end

    N = size(results,2);
    col = (1:N).';
    isApex = strcmp(sec.Type, 'apex');
    on_section = false(N,1);
    residual = NaN(N,1);
    n_crossings = zeros(N,1);
    rate = NaN(N,1);
    R1 = false(N,1);
    R2 = false(N,1);
    event_gap = NaN(N,1);
    reset_gap = NaN(N,1);
    n_tied = zeros(N,1);
    flights = NaN(N,1);
    resetPhase = NaN(3,N);
    contact = false(N,4);
    tied = false(N,8);
    liveData = false(N,1);
    if ~isApex
        on_section = results(13 + sec.EventIndex,:).' == 0;
        otherTouchdowns = setdiff(1:2:7, 2*sec.LegIndex - 1);
    end
    for j = 1:N
        Z = results(1:22,j);
        Para = results(23:29,j);
        period = Z(22);
        if isfinite(period) && period > 0 && all(isfinite(Z(14:21)))
            events = mod(Z(14:21), period);
            flights(j) = CountFlights(events, period, sec.TieTolerance);
            if ~isApex
                resetPhase(:,j) = mod(events(otherTouchdowns) - events(sec.EventIndex), period)/period;
            end
        end
        try
            [cross, stride] = SectionCrossings(Z, Para, sec);
        catch
            continue;
        end
        n_crossings(j) = numel(cross);
        if isApex || on_section(j)
            % The cached stride has the residual used by
            % PoincareSectionResidual before deleting the apex row.
            r = stride.residual;
            if ~isApex, r(9) = []; end
            residual(j) = norm(r, inf);
        end
        if isempty(cross), continue; end
        k = 1;
        if isApex
            start = find([cross.is_start], 1);
            on_section(j) = ~isempty(start);
            if on_section(j), k = start; end
        end
        c = cross(k);
        rate(j) = c.rate;
        R1(j) = c.R1;
        R2(j) = c.R2;
        event_gap(j) = c.event_gap;
        reset_gap(j) = c.reset_gap;
        n_tied(j) = nnz(c.tied);
        if ~isApex || on_section(j)
            contact(j,:) = c.contact;
            tied(j,:) = c.tied;
            liveData(j) = ~any(isnan(results(:,j))) && CompleteStride(stride, period);
        end
    end
    regular = R1 & R2;

    %% Steps and breaks at consecutive columns
    [stateBreaks, stateInfo] = BranchBreaks(results);
    body = results;
    body(6:13,:) = 0;
    [bodyBreaks, bodyInfo] = BranchBreaks(body);
    step_state = NaN(N,1);
    step_body = NaN(N,1);
    break_state = false(N,1);
    break_body = false(N,1);
    reset_crossing = false(N,1);
    step_state(1:end-1) = stateInfo.steps(:);
    step_body(1:end-1) = bodyInfo.steps(:);
    break_state(1:end-1) = stateBreaks(:);
    break_body(1:end-1) = bodyBreaks(:);
    if ~isApex
        reset_crossing(1:end-1) = any(abs(diff(resetPhase, 1, 2)) > 0.5, 1).';
    end
    step_live = LiveSteps(results, contact, tied, liveData);
    break_live = LiveBreaks(step_live);

    T = table(col, on_section, residual, n_crossings, rate, R1, R2, regular, ...
        event_gap, reset_gap, n_tied, flights, step_state, step_body, ...
        break_state, break_body, reset_crossing, step_live, break_live);
    maxResidual = NaN;
    measured = ~isnan(residual);
    if any(measured), maxResidual = max(residual(measured)); end
    summary = struct('columns', N, 'off_section', nnz(~on_section), ...
        'irregular', nnz(~regular), 'R1_failures', nnz(~R1), 'R2_failures', nnz(~R2), ...
        'breaks_state', nnz(break_state), 'breaks_body', nnz(break_body), ...
        'reset_crossings', nnz(reset_crossing), 'no_flight', nnz(flights == 0), ...
        'max_residual', maxResidual, 'breaks_live', nnz(break_live));
end

function complete = CompleteStride(stride, period)
    % The integrator can return a partial trajectory without throwing.
    complete = false;
    if isempty(stride.T) || any(~isfinite(stride.T(:))) || any(~isfinite(stride.Y(:)))
        return;
    end
    duration = stride.T(end) - stride.T(1);
    complete = duration > 0 && abs(duration - period) <= max(1e-12, 16*eps(double(period)));
end

function steps = LiveSteps(results, contact, tied, available)
    results = double(results);
    N = size(results,2);
    steps = NaN(N,1);
    alwaysLive = [1:5 6 8 10 12 22];
    rateRows = [7 9 11 13];
    liveRates = ~contact & ~tied(:,1:2:7);
    for j = 1:N-1
        if ~available(j) || ~available(j+1), continue; end
        rows = [alwaysLive, rateRows(liveRates(j,:) & liveRates(j+1,:))];
        stateDiff = results(rows,j+1) - results(rows,j);
        phaseDiff = results(14:21,j+1)/results(22,j+1) - results(14:21,j)/results(22,j);
        timeDiff = results(22,j)*(mod(phaseDiff + 0.5, 1) - 0.5);
        steps(j) = norm([stateDiff; timeDiff], 2);
    end
end

function breaks = LiveBreaks(steps)
    breaks = false(size(steps));
    if numel(steps) < 5, return; end
    pairSteps = steps(1:end-1);
    measured = ~isnan(pairSteps);
    if ~any(measured), return; end

    % Use the default BranchBreaks thresholds on the supplied distances.
    adjacent = pairSteps;
    adjacent(~measured) = 0;
    neighbours = max([0; adjacent(1:end-1)], [adjacent(2:end); 0]);
    breaks(1:end-1) = pairSteps > 10*median(pairSteps(measured)) & ...
        pairSteps > 4*neighbours & pairSteps > 0.05;
end

function count = CountFlights(events, period, tieTolerance)
    td = events(1:2:7);
    lo = events(2:2:8);
    duration = mod(lo - td, period);
    active = duration > 0;
    if ~any(active)
        count = double(period > tieTolerance*period);
        return;
    end
    % Positive-duration stance endpoints split the circle into intervals
    % with constant contact. Include the interval across time zero.
    boundary = unique([td(active); lo(active)]);
    widths = diff([boundary; boundary(1) + period]);
    midpoint = boundary + widths/2;
    inStance = mod(midpoint - td(active).', period) < duration(active).';
    count = nnz(widths > tieTolerance*period & ~any(inStance, 2));
end
