%% Gait_Identification  Gait of a periodic solution or of a solution branch
%   [GAIT, ABBR, COLOR, LINETYPE] = Gait_Identification(X) classifies one
%   solution X (22x1, or 29x1 with the parameters; rows 1:22 are used) from
%   its event timings. GAIT is the name and ABBR the abbreviation (strings),
%   COLOR the plot colour. LINETYPE is kept as the fourth output for
%   existing callers and is always '-'. Line styles are chosen in the GUI.
%   [...] = Gait_Identification(RESULTS) for a branch (22xN or 29xN,
%   N > 1) classifies the 10 columns round(linspace(1, N, 10)) and returns
%   the most common abbreviation; a tie goes to the abbreviation that is
%   most common over all columns. GAIT and COLOR come from the first
%   sampled column with that abbreviation.
%   [..., INFO] = Gait_Identification(...) also returns a struct:
%       valid             false when the state cannot be classified
%       symmetric         true for a symmetrical gait (Hildebrand)
%       pattern           footfall pattern (PK, B, APC, ATR, F, H, G; PC, TR, TL)
%       suspension        'G' gathered, 'E' extended, 'N' neutral, '' none
%       inPlace           true for a symmetrical or asymmetrical gait with
%                         |mean speed| <= 1e-6 (false without parameters)
%       meanSpeed         x displacement over the stride / T (NaN without
%                         the parameter rows)
%       flights           number of flight phases in the stride
%       abbr              abbreviation (char)
%       key               pattern + [IP] + suspension (asymmetrical), or
%                         pattern + suffix without IP (symmetrical): what
%                         "same gait" means for seeds
%       name              gait name (char)
%       maxStance         largest number of legs on the ground at once
%       duty              stance fraction in BL, FL, BR, FR order (1x4)
%       lateralPhase      phase of FL touchdown after BL touchdown in [0, 1)
%       footfallSequence  'lateral' or 'diagonal' for symmetrical gaits
%                         outside Tol of phase 0 or 0.5; '' otherwise
%       symmetryDefect    largest deviation from half a stride between
%                         left and right touchdown or liftoff in each pair
%       pairDefect        smaller of the PC and TR pairing errors (largest
%                         paired event separation in strides); NaN for
%                         asymmetrical gaits
%       sampleColumns     the classified columns (1 for one solution)
%       sampleAbbr        their abbreviations (cell array)
%       apexCount         apexes per stride of the sampled columns (NaN
%                         where not counted: one solution, no parameters)
%       multiApex         most sampled columns have more than one apex
%
%   Definitions. Timings are
%   taken modulo the period T and compared on the circle; two events are
%   equal when they are within Tol = 1e-8 of a stride (the stored solutions
%   agree to 4.2e-9 where the gait makes events coincide).
%     Symmetrical: in the hind pair and in the fore pair, touchdown and
%       liftoff of the right leg are half a stride after the left leg's.
%       PC (ipsilateral legs together), TR (diagonal legs together), TL
%       otherwise; '-W' / '-A' (walk, amble) as before.
%       Hildebrand's lateral sequence has lateralPhase in (Tol, 0.5 - Tol);
%       the diagonal sequence has lateralPhase in (0.5 + Tol, 1 - Tol).
%     Asymmetrical footfall pattern, from pairs with equal touchdown and
%       liftoff: PK all four, B hind and fore pairs, APC left legs and right
%       legs, ATR diagonal legs, F hind pair only (fore legs spread), H fore
%       pair only (hind legs spread), G none.
%     Suspension at the stored apex, feet vs hips: a foot sits sin(alpha)
%       leg lengths ahead of its hip along the torso, so the feet are
%       sB - sF leg lengths closer together than the hips (sF, sB: mean
%       sin(alpha) of the fore and of the hind legs). Gathered (G)
%       when sF - sB < -SuspensionBand, extended (E) when > SuspensionBand,
%       neutral (N, feet about under the hips) in between; SuspensionBand =
%       0.05 leg lengths. Dropped for PK, APC and ATR. The stored apex is
%       the canonical one (PoincareSectionRegulation), so the letter
%       describes the orbit at that apex.
%     Flight phases: gaps longer than Tol*T in the union of the four
%       stance intervals on the circle.
%     Maximum stance for symmetrical gaits: neighboring events separated
%       by at most Tol*T form groups by single linkage, including across
%       the end of the stride. Count stance between consecutive groups.
%       A leg with both events in the same group contributes stance in
%       every cell when its duty exceeds one half, and no stance otherwise.
%       Asymmetrical gaits keep the event-midpoint count. Duty for either
%       uses the original timings, as mod(liftoff - touchdown, T) / T.
%     In place: |mean speed| <= 1e-6 (integrated from the 29-row
%       solution; a 22-row solution is never in place). IP follows the
%       pattern, and for PK, APC and ATR the suspension letter is shown
%       when it is G or E (legs spread) and left out when N.
%     Asymmetrical ABBR = pattern + [IP] + suspension + flights, e.g.
%       BE2, FG1, FN2, PK1, APC1, PKIP1, PKIPG1, BIPG2.
%     Symmetrical ABBR = pattern + [IP] + suffix, e.g. PCIP, TRIP-W.
%
%   Colours (orderedcolors('gem12'), MATLAB 2023a):
%       Pronking     [0      0.4470 0.7410]
%       Bounding     [0.8500 0.3270 0.0980]
%       F (fore spread) [0.4660 0.6740 0.1880]
%       H (hind spread) [0.9290 0.6940 0.1270]
%       Galloping    [0.4940 0.1840 0.5560]
%       Pacing, APC  [0.7960 0.5170 0.3640]
%       Trotting, ATR [0     0.6390 0.6390]
%       Tolting      [0.6350 0.0780 0.1840]
%
%   See also EventTimingRegulation, SeedGait_Quadruped_v2, ApexStructure.

function [gait, abbr, color_plot, linetype, info] = Gait_Identification(results)
    if size(results, 1) == 1 && numel(results) >= 22
        results = results(:);
    end
    if size(results, 2) <= 1
        info = TypeOfGait(results, MeanSpeed(results));
        info.sampleColumns = 1;
        info.sampleAbbr = {info.abbr};
        info.apexCount = NaN;
        info.multiApex = false;
    else
        info = BranchGait(results);
    end
    gait = string(info.name);
    abbr = string(info.abbr);
    color_plot = info.color;
    linetype = '-';
    info = rmfield(info, 'color');
end

%% Branch: most common gait of 10 columns
function info = BranchGait(results)
    N = size(results, 2);
    columns = unique(round(linspace(1, N, 10)));
    % Apexes per stride and mean speed of the sampled columns (one
    % integration each; needs the parameters)
    apexCount = NaN(1, numel(columns));
    speed = NaN(1, numel(columns));
    if size(results, 1) >= 29
        for k = 1:numel(columns)
            try
                [apex, stride] = ApexStructure(results(1:22, columns(k)), results(23:29, columns(k)));
                apexCount(k) = numel(apex);
                speed(k) = (stride.Y(end,1) - stride.Y(1,1)) / (stride.T(end) - stride.T(1));
            catch
                % an orbit that does not integrate is not counted
            end
        end
    end
    for k = numel(columns):-1:1
        samples(k) = TypeOfGait(results(:, columns(k)), speed(k));
    end
    labels = {samples.abbr};
    validLabels = labels([samples.valid]);
    if isempty(validLabels)
        info = samples(1);
    else
        [names, ~, which] = unique(validLabels, 'stable');
        counts = accumarray(which(:), 1).';
        best = find(counts == max(counts));
        if numel(best) > 1
            allLabels = cell(1, N);
            for j = 1:N
                column = TypeOfGait(results(:, j), MeanSpeed(results(:, j)));
                allLabels{j} = column.abbr;
            end
            allCounts = cellfun(@(name) sum(strcmp(allLabels, name)), names(best));
            [~, i] = max(allCounts);
            best = best(i);
        end
        info = samples(find(strcmp(labels, names{best}), 1));
    end
    info.sampleColumns = columns;
    info.sampleAbbr = labels;
    info.apexCount = apexCount;
    counted = isfinite(info.apexCount);
    info.multiApex = any(counted) && nnz(info.apexCount(counted) > 1) > nnz(counted) / 2;
end

%% Mean speed over the stride (NaN without the parameter rows)
function v = MeanSpeed(X)
    v = NaN;
    X = double(X(:));
    if numel(X) < 29 || ~all(isfinite(X(1:29))), return; end
    try
        [~, t, Y] = Quadrupedal_ZeroFun_v2(X(1:22).', X(23:29).', 'skipSolve');
        v = (Y(end,1) - Y(1,1)) / (t(end) - t(1));
    catch
    end
end

%% One solution
function info = TypeOfGait(X, meanSpeed)
    if nargin < 2, meanSpeed = NaN; end
    Tol = 1e-8;
    SpeedTol = 1e-6;                           % |mean speed| of a gait in place
    info = struct('valid', false, 'symmetric', false, 'pattern', '', ...
        'suspension', '', 'inPlace', false, 'meanSpeed', meanSpeed, ...
        'flights', NaN, 'abbr', 'n/a', 'key', 'n/a', ...
        'name', 'Unknown', 'maxStance', NaN, ...
        'duty', NaN(1, 4), 'lateralPhase', NaN, 'footfallSequence', '', ...
        'symmetryDefect', NaN, 'pairDefect', NaN, ...
        'color', [0.5 0.5 0.5]);
    X = double(X(:));
    if numel(X) < 22 || ~all(isfinite(X(1:22))) || X(22) <= 0
        return;
    end
    T = X(22);
    t = mod(X(14:21), T);
    td = t([1 3 5 7]);      % touchdown BL FL BR FR
    lo = t([2 4 6 8]);      % liftoff   BL FL BR FR
    BL = 1; FL = 2; BR = 3; FR = 4;
    phase = @(a, b) min(mod(a - b, T), T - mod(a - b, T)) / T;   % in [0, 0.5]
    together = @(i, j) phase(td(i), td(j)) <= Tol && phase(lo(i), lo(j)) <= Tol;
    halfDefect = @(i, j) max(abs(phase(td(i), td(j)) - 0.5), ...
        abs(phase(lo(i), lo(j)) - 0.5));
    info.symmetryDefect = max(halfDefect(BL, BR), halfDefect(FL, FR));
    symmetric = info.symmetryDefect <= Tol;
    [flights, maxStance] = StanceStructure(td, lo, T, Tol, symmetric);
    info.flights = flights;
    info.maxStance = maxStance;
    info.duty = (mod(lo - td, T) / T).';
    info.lateralPhase = mod(td(FL) - td(BL), T) / T;
    info.valid = true;

    inPlace = isfinite(meanSpeed) && abs(meanSpeed) <= SpeedTol;
    place = '';
    if inPlace, place = 'IP'; end

    if symmetric
        % Symmetrical gaits
        info.symmetric = true;
        info.inPlace = inPlace;
        pairDistance = @(i, j) max(phase(td(i), td(j)), phase(lo(i), lo(j)));
        paceDefect = max(pairDistance(BL, FL), pairDistance(BR, FR));
        trotDefect = max(pairDistance(BL, FR), pairDistance(FL, BR));
        info.pairDefect = min(paceDefect, trotDefect);
        if info.lateralPhase > Tol && info.lateralPhase < 0.5 - Tol
            info.footfallSequence = 'lateral';
        elseif info.lateralPhase > 0.5 + Tol && info.lateralPhase < 1 - Tol
            info.footfallSequence = 'diagonal';
        end
        if together(BL, FL) && together(BR, FR)
            pattern = 'PC'; name = 'Pacing'; info.color = [0.7960 0.5170 0.3640];
            [suffix, nameSuffix] = WalkByFlights(flights);
        elseif together(BL, FR) && together(FL, BR)
            pattern = 'TR'; name = 'Trotting'; info.color = [0 0.6390 0.6390];
            [suffix, nameSuffix] = WalkByFlights(flights);
        else
            pattern = 'TL'; name = 'Tolting'; info.color = [0.6350 0.0780 0.1840];
            if maxStance > 2
                suffix = '-W'; nameSuffix = '-Walk';
            elseif maxStance > 1
                suffix = '-A'; nameSuffix = '-Amble';
            else
                suffix = ''; nameSuffix = '';
            end
        end
        info.pattern = pattern;
        info.abbr = [pattern place suffix];
        info.key = [pattern suffix];
        info.name = [name nameSuffix];
        if inPlace
            info.name = [info.name ' in Place'];
        end
        return;
    end

    % Asymmetrical gaits
    if together(BL, BR) && together(FL, FR) && together(BL, FL)
        pattern = 'PK'; name = 'Pronking'; info.color = [0 0.4470 0.7410];
    elseif together(BL, BR) && together(FL, FR)
        pattern = 'B'; name = 'Bounding'; info.color = [0.8500 0.3270 0.0980];
    elseif together(BL, FL) && together(BR, FR)
        pattern = 'APC'; name = 'Asymmetrical Pacing'; info.color = [0.7960 0.5170 0.3640];
    elseif together(BL, FR) && together(FL, BR)
        pattern = 'ATR'; name = 'Asymmetrical Trotting'; info.color = [0 0.6390 0.6390];
    elseif together(BL, BR)
        pattern = 'F'; name = 'Half-Bounding with Front Legs Spread'; info.color = [0.4660 0.6740 0.1880];
    elseif together(FL, FR)
        pattern = 'H'; name = 'Half-Bounding with Hind Legs Spread'; info.color = [0.9290 0.6940 0.1270];
    else
        pattern = 'G'; name = 'Galloping'; info.color = [0.4940 0.1840 0.5560];
    end

    if inPlace
        name = [name ' in Place'];
    end
    % Feet vs hips: a foot sits sin(alpha) ahead of its hip along the
    % torso (unit leg), so the feet are closer together than the hips
    % when the fore feet are further back than the hind feet. PK, APC and
    % ATR show the letter only when the legs are spread (G or E).
    SuspensionBand = 0.05;                     % leg lengths
    sB = (sin(X(6)) + sin(X(10))) / 2;        % hind legs BL, BR
    sF = (sin(X(8)) + sin(X(12))) / 2;        % fore legs FL, FR
    if sF < sB - SuspensionBand
        suspension = 'G'; name = [name ' with Gathered Suspension'];
    elseif sF > sB + SuspensionBand
        suspension = 'E'; name = [name ' with Extended Suspension'];
    elseif any(strcmp(pattern, {'PK', 'APC', 'ATR'}))
        suspension = '';
    else
        suspension = 'N'; name = [name ' with Neutral Suspension'];
    end
    info.pattern = pattern;
    info.suspension = suspension;
    info.inPlace = inPlace;
    info.abbr = sprintf('%s%s%s%d', pattern, place, suspension, flights);
    info.key = [pattern place suspension];
    if flights == 1
        info.name = sprintf('%s, 1 Flight Phase', name);
    else
        info.name = sprintf('%s, %d Flight Phases', name, flights);
    end
end

function [suffix, nameSuffix] = WalkByFlights(flights)
    if flights ~= 2
        suffix = '-W'; nameSuffix = '-Walk';
    else
        suffix = ''; nameSuffix = '';
    end
end

%% Flight phases and legs in stance on the circle
function [flights, maxStance] = StanceStructure(td, lo, T, Tol, symmetric)
    intervals = zeros(0, 2);
    for i = 1:4
        if td(i) <= lo(i)
            intervals(end + 1, :) = [td(i) lo(i)]; %#ok<AGROW>
        else
            intervals(end + 1, :) = [td(i) T]; %#ok<AGROW>
            intervals(end + 1, :) = [0 lo(i)]; %#ok<AGROW>
        end
    end
    intervals = sortrows(intervals);
    merged = intervals(1, :);
    for i = 2:size(intervals, 1)
        if intervals(i, 1) <= merged(end, 2) + Tol*T
            merged(end, 2) = max(merged(end, 2), intervals(i, 2));
        else
            merged(end + 1, :) = intervals(i, :); %#ok<AGROW>
        end
    end
    gaps = [merged(2:end, 1) - merged(1:end-1, 2); T - merged(end, 2) + merged(1, 1)];
    flights = sum(gaps > Tol*T);

    if ~symmetric
        maxStance = AsymmetricalMaxStance(td, lo, T, Tol);
        return;
    end

    % td and lo are already modulo T. Join adjacent events within Tol*T,
    % including the last and first groups if the gap across zero is small.
    [events, order] = sort([td(:); lo(:)]);
    groups = cumsum([true; diff(events) > Tol*T]);
    if T - events(end) + events(1) <= Tol*T
        groups(groups == groups(end)) = 1;
    end
    eventGroup = zeros(size(groups));
    eventGroup(order) = groups;

    % Start in the wrap cell. Same-group events cancel in the sweep, so a
    % leg with near-full duty must contribute to the initial count.
    tdGroup = eventGroup(1:4);
    loGroup = eventGroup(5:8);
    fullStance = tdGroup == loGroup & mod(lo - td, T) > T/2;
    wrapCount = sum(tdGroup > loGroup | fullStance);
    changes = accumarray(eventGroup, [ones(4, 1); -ones(4, 1)]);
    maxStance = max(wrapCount + cumsum(changes));
end

%% Preserve the event-midpoint count for asymmetrical branch data
function maxStance = AsymmetricalMaxStance(td, lo, T, Tol)
    points = unique([0; td(:); lo(:); T]);
    points = points([true; diff(points) > Tol*T]);
    mids = (points(1:end-1) + points(2:end)) / 2;
    if isempty(mids), mids = T/2; end
    count = zeros(size(mids));
    for i = 1:4
        if td(i) <= lo(i)
            inStance = mids > td(i) & mids < lo(i);
        else
            inStance = mids > td(i) | mids < lo(i);
        end
        count = count + inStance;
    end
    maxStance = max(count);
end
