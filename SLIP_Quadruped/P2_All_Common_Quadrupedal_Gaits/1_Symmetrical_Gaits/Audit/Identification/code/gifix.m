function gifix()
% Timing fixtures for Gait_Identification (synthetic 22-row columns; only events and T matter).
X = zeros(22,1); X(2) = 1; X(22) = 1;
% event rows: BL td/lo 14/15, FL 16/17, BR 18/19, FR 20/21; Codex's code order is BL FL BR FR
td = [0 .299999991 .5 .799999991]; lo = [.299999998 .800000009 .799999998 .300000009];
lab(1) = Label(X, td, lo);
s = 0.299999982; lab(2) = Label(X, mod(td - s, 1), mod(lo - s, 1));
fprintf('maxStance fixture: origin 0 -> %s, shifted origin -> %s\n', lab(1), lab(2));
% same pattern, true triple support of 1e-3 of a stride: both origins
td2 = [0 .299 .5 .799]; lo2 = [.3 .8 .8 .3];
fprintf('wider triple support: origin 0 -> %s, shifted -> %s\n', Label(X, td2, lo2), Label(X, mod(td2 - s, 1), mod(lo2 - s, 1)));
% two-beat with unequal hind/fore duty (q = 0): touchdowns paired, liftoffs not
fprintf('q = 0, hind duty 0.4, fore duty 0.3: %s\n', Label(X, [0 0 .5 .5], [.4 .3 .9 .8]));
% q = 0.25, duty 0.3 (zero flights expected), 0.2 at q .15 (two), 0.1 at q .25 (four)
for c = [0.25 0.30; 0.15 0.20; 0.25 0.10].'
    q = c(1); d = c(2); t = [0 q .5 q+.5]; [l, inf1] = Label(X, t, mod(t + d, 1));
    fprintf('q %.2f duty %.2f: %s, flights %d, maxStance %d\n', q, d, l, inf1.flights, inf1.maxStance);
end
% all duties 0.5 + 5e-9 at q = 0.25: Hildebrand walk; label?
t = [0 .25 .5 .75]; [l, inf1] = Label(X, t, mod(t + 0.5 + 5e-9, 1)); fprintf('q .25 duty .5+5e-9: %s maxStance %d\n', l, inf1.maxStance);
t = [0 .25 .5 .75]; [l, inf1] = Label(X, t, mod(t + 0.5 + 1e-4, 1)); fprintf('q .25 duty .5+1e-4: %s maxStance %d\n', l, inf1.maxStance);
end
function [a, info] = Label(X, td, lo)
X([14 16 18 20]) = td; X([15 17 19 21]) = lo;
[~, a, ~, ~, info] = Gait_Identification(X);
end
