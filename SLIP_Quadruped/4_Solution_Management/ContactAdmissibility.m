function adm = ContactAdmissibility(results, admOPTS)
%CONTACTADMISSIBILITY Contact rules of each periodic solution: push, forward, retract.
%   ADM = ContactAdmissibility(RESULTS) integrates each column of a 29xN
%   branch once (Quadrupedal_ZeroFun_v2 with 'skipSolve') and returns a
%   struct of 1xN fields (4xN for tdRate):
%       minLegForce   smallest stance leg force k*(l - length); < 0: a leg
%                     pulls on the ground
%       meanSpeed     x displacement over the stride / T
%       energy        conserved energy (dx^2+dy^2)/2 + J*dphi^2/2 + y + stance
%                     spring energy, at the stored start (M = g = 1)
%       tdRate        leg angle rate dalpha of BL, FL, BR, FR (relative to
%                     the torso) at the last swing sample before touchdown
%       minClearance  lowest swinging foot; reported only (the model swings
%                     the legs at rest length, which assumes they shorten)
%       inPlace       |meanSpeed| <= SpeedTolerance
%       push          minLegForce >= -PushTolerance
%       forward       meanSpeed >= -SpeedTolerance (gaits in place pass)
%       retract       every leg lands swinging against the direction of
%                     travel, sign(meanSpeed)*tdRate < 0; not tested where
%                     |meanSpeed| < RetractionMinSpeed (gaits in place,
%                     where PIP lands with tdRate = 0)
%       accepted      no rule broken that the settings forbid
%       broken        cell array: the forbidden rules each column breaks
%       valid         the column could be integrated
%   and ADM.settings, the settings used.
%
%   ADM = ContactAdmissibility(RESULTS, ADMOPTS) sets (defaults):
%       AllowTension        false   push is not required
%       AllowNegativeSpeed  false   forward is not required
%       RequireRetraction   true    retract is required
%       PushTolerance       1e-6
%       SpeedTolerance      1e-6
%       RetractionMinSpeed  0.05
%   The same three settings are continuation settings
%   (NumericalContinuation1D_Quadruped_v2 and the GUI's Continuation tab);
%   ContinuationAdmissibilitySettings gives the defaults and presets.
%
%   See also ContinuationAdmissibilitySettings, Quadrupedal_ZeroFun_v2.

    if nargin < 2 || isempty(admOPTS), admOPTS = struct(); end
    s = ContinuationAdmissibilitySettings(admOPTS);
    N = size(results, 2);
    adm = struct('minLegForce', NaN(1,N), 'meanSpeed', NaN(1,N), 'energy', NaN(1,N), 'tdRate', NaN(4,N), ...
        'minClearance', NaN(1,N), 'inPlace', false(1,N), 'push', false(1,N), ...
        'forward', false(1,N), 'retract', false(1,N), 'accepted', false(1,N), ...
        'broken', {repmat({{}}, 1, N)}, 'valid', false(1,N), 'settings', s);
    for j = 1:N
        m = Measure(results(:, j));
        if ~m.valid
            adm.broken{j} = {'invalid'};
            continue;
        end
        adm.valid(j) = true;
        adm.minLegForce(j) = m.minLegForce; adm.meanSpeed(j) = m.meanSpeed; adm.energy(j) = m.energy;
        adm.tdRate(:, j) = m.tdRate; adm.minClearance(j) = m.minClearance;
        adm.inPlace(j) = abs(m.meanSpeed) <= s.SpeedTolerance;
        adm.push(j) = m.minLegForce >= -s.PushTolerance;
        adm.forward(j) = m.meanSpeed >= -s.SpeedTolerance;
        if abs(m.meanSpeed) < s.RetractionMinSpeed
            adm.retract(j) = true;
        else
            adm.retract(j) = all(sign(m.meanSpeed) * m.tdRate < 0);
        end
        broken = {};
        if ~adm.push(j) && ~s.AllowTension, broken{end+1} = 'push'; end %#ok<AGROW>
        if ~adm.forward(j) && ~s.AllowNegativeSpeed, broken{end+1} = 'forward'; end %#ok<AGROW>
        if ~adm.retract(j) && s.RequireRetraction, broken{end+1} = 'retract'; end %#ok<AGROW>
        adm.broken{j} = broken;
        adm.accepted(j) = isempty(broken);
    end
end

function m = Measure(c)
    m = struct('valid', false, 'minLegForce', NaN, 'meanSpeed', NaN, 'energy', NaN, 'tdRate', NaN(4,1), 'minClearance', NaN);
    try
        [~, t, Y, P, G] = Quadrupedal_ZeroFun_v2(c(1:22).', c(23:29).', 'skipSolve');
    catch
        return;
    end
    if isempty(t) || any(~isfinite(Y(:))), return; end
    t = t(:); l = c(26); lb = c(28);
    m.meanSpeed = (Y(end,1) - Y(1,1)) / (t(end) - t(1));
    yB = Y(:,3) - lb*sin(Y(:,5)); yF = Y(:,3) + (1-lb)*sin(Y(:,5));
    hip = {yB, yF, yB, yF}; angle = [7 9 11 13];
    force = inf; clear = inf;
    k = c(23); J = c(25); kr = c(29);
    stiff = [2*k/(1+1/kr), 2*k/(1+kr), 2*k/(1+1/kr), 2*k/(1+kr)];
    m.energy = 0.5*(Y(1,2)^2 + Y(1,4)^2) + Y(1,3);
    if isfinite(J), m.energy = m.energy + 0.5*J*Y(1,6)^2; end
    for L = 1:4
        td = P(2*L-1); lo = P(2*L);
        on = InContact(t, td, lo);
        a = Y(:, angle(L)) + Y(:,5);
        if any(on), force = min(force, min(G(on, L))); end
        if InContact(t(1), td, lo)
            m.energy = m.energy + 0.5*stiff(L)*(l - hip{L}(1)/cos(a(1)))^2;
        end
        if any(~on), clear = min(clear, min(hip{L}(~on) - l*cos(a(~on)))); end
        % last swing sample before touchdown: the first row written at the
        % touchdown time holds the state before the leg's reset; a
        % touchdown at the stored start is reached at the end of the stride
        if td < 1e-12
            k = numel(t);
        else
            k = find(abs(t - td) < 1e-12, 1, 'first');
        end
        if ~isempty(k), m.tdRate(L) = Y(k, angle(L) + 1); end
    end
    if ~isfinite(force), force = NaN; end
    if ~isfinite(clear), clear = NaN; end
    m.minLegForce = force; m.minClearance = clear;
    m.valid = isfinite(m.meanSpeed);
end

function c = InContact(t, td, lo)
    if td < lo
        c = t > td & t < lo;
    else
        c = t < lo | t > td;
    end
end
